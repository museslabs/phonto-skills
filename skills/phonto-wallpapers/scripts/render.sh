#!/usr/bin/env bash
# Renders frames of a phonto wallpaper without touching the desktop, so that
# you can look at them. It only runs `phonto dump`, never phonto's play mode.
#
#   render.sh WALLPAPER [options]
#
# WALLPAPER is a .glsl file, a pack folder, or its manifest.toml. A folder
# with one .glsl and no manifest.toml renders that .glsl, because phonto
# would take the folder for a video.
#
#   -a, --at "1 4 10"       the seconds to render (default "1 4 10")
#   -s, --size "WxH ..."    the size of each frame, or several sizes
#                           (default 1280x720)
#   -o, --out DIR           where the PNGs go (default: a new folder under
#                           $TMPDIR or /tmp, so frames never land in a repo)
#   -i, --input NAME=NUMS   give the input NAME these numbers, e.g. load="2 1.5 1"
#   -c, --command NAME=CMD  give the input NAME what CMD prints (it runs once)
#   -d, --define NAME=VAL   render a copy with `#define NAME VAL` in its shaders
#   -l, --location LAT,LON  the [location] for iLocation, e.g. 37.98,23.73
#   -p, --phonto PATH       the phonto binary (default $PHONTO, else phonto)
#
# phonto runs with a new, empty configuration in a temporary folder. So it
# never reads or writes your own config.toml, and it never runs your own
# [[input]] commands. Each input keeps its default from manifest.toml unless
# you give it a value with --input or --command. When an input is given
# twice, the last one wins. RUST_LOG defaults to warn, so a command that
# fails or prints a word shows a warning.
#
# It writes OUT/<name>-<seconds>s.png for each moment (with several sizes,
# OUT/<name>-<WxH>-<seconds>s.png) and, with ImageMagick, OUT/<name>-sheet.png
# with all of them, scaled down. It prints the path of each file. Judge fine
# detail, thin lines and banding on the full-size frames, not on the sheet.
set -euo pipefail

usage() { awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"; exit "${1:-0}"; }
need() { [ $# -ge 2 ] && [ -n "$2" ] || { echo "render.sh: $1 needs a value" >&2; exit 2; }; }

wallpaper=""
moments="1 4 10"
size="1280x720"
out=""
phonto="${PHONTO:-phonto}"
location=""
inputs=()
defines=()
hint=""

while [ $# -gt 0 ]; do
  case "$1" in
    -a|--at) need "$@"; moments="$2"; shift 2 ;;
    -s|--size) need "$@"; size="$2"; shift 2 ;;
    -o|--out) need "$@"; out="$2"; shift 2 ;;
    -i|--input) need "$@"; inputs+=("input:$2"); shift 2 ;;
    -c|--command) need "$@"; inputs+=("command:$2"); shift 2 ;;
    -d|--define) need "$@"; defines+=("$2"); shift 2 ;;
    -l|--location) need "$@"; location="$2"; shift 2 ;;
    -p|--phonto) need "$@"; phonto="$2"; shift 2 ;;
    -h|--help) usage 0 ;;
    -*) echo "render.sh: unknown option $1" >&2; usage 2 >&2 ;;
    *) [ -z "$wallpaper" ] || { echo "render.sh: one wallpaper at a time" >&2; exit 2; }
       wallpaper="$1"; shift ;;
  esac
done
[ -n "$wallpaper" ] || usage 2 >&2
[ -e "$wallpaper" ] || { echo "render.sh: $wallpaper does not exist" >&2; exit 2; }
command -v "$phonto" >/dev/null 2>&1 || {
  echo "render.sh: no phonto at '$phonto'. Install phonto 0.6.0 or newer, or pass --phonto PATH" >&2
  exit 2
}
export RUST_LOG="${RUST_LOG:-warn}"

# The frames are named after the folder or the .glsl the caller gave. phonto
# gets the pack folder, or the .glsl file of a folder without a manifest.
target="${wallpaper%/}"
case "$target" in manifest.toml|*/manifest.toml) target="$(dirname "$target")" ;; esac
name="$(basename "$target")"
name="${name%.glsl}"
[ "$name" != . ] || name="$(basename "$PWD")"
if [ -d "$target" ] && [ ! -f "$target/manifest.toml" ]; then
  set -- "$target"/*.glsl
  [ -f "$1" ] || set --
  if [ $# -ne 1 ]; then
    echo "render.sh: $target has no manifest.toml and $# .glsl files. Pass one .glsl file, or add a manifest.toml" >&2
    exit 2
  fi
  echo "render.sh: $target has no manifest.toml, so phonto would take it for a video. Rendering $1 instead" >&2
  target="$1"
fi

work="$(mktemp -d "${TMPDIR:-/tmp}/phonto-render.XXXXXX")"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/config/phonto"

# A TOML basic string: backslashes and quotes escaped.
toml_string() { printf '"%s"' "$(printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g')"; }

# The names in the pack's [inputs] table. A single .glsl file has none.
declared=""
if [ -d "$target" ]; then
  declared="$(awk '/^[ \t]*\[/ { s = ($0 ~ /^[ \t]*\[inputs\][ \t]*(#.*)?$/); next }
    s && /^[ \t]*[A-Za-z]/ { sub(/^[ \t]*/, ""); sub(/[ \t]*=.*/, ""); printf " %s", $0 }' "$target/manifest.toml")"
fi

config="$work/config/phonto/config.toml"
: > "$config"
if [ -n "$location" ]; then
  printf '[location]\nlatitude = %s\nlongitude = %s\n\n' "${location%%,*}" "${location#*,}" >> "$config"
fi
# Newest first, and each name once: phonto uses the first entry for a name.
seen=" "
i=${#inputs[@]}
while [ "$i" -gt 0 ]; do
  i=$((i - 1))
  kind="${inputs[$i]%%:*}"; rest="${inputs[$i]#*:}"
  case "$rest" in *=*) ;; *) echo "render.sh: --$kind takes NAME=VALUE, not '$rest'" >&2; exit 2 ;; esac
  name_in="${rest%%=*}"; value="${rest#*=}"
  case "$name_in" in
    ''|[!A-Za-z]*|*[!A-Za-z0-9_]*) echo "render.sh: '$name_in' is not an input name" >&2; exit 2 ;;
  esac
  case "$seen" in *" $name_in "*) continue ;; esac
  seen="$seen$name_in "
  case "$declared " in *" $name_in "*) ;;
    *) echo "render.sh: warning: $wallpaper declares no input '$name_in', so phonto ignores --$kind $name_in" >&2 ;;
  esac
  if [ "$kind" = input ]; then value="echo $value"; fi
  printf '[[input]]\nname = "%s"\ncommand = %s\nevery = 1\n\n' "$name_in" "$(toml_string "$value")" >> "$config"
done

# With --define, render a copy, so the wallpaper itself never changes. The
# match is the one the Pinakothiki preview uses for its `defines`.
if [ ${#defines[@]} -gt 0 ]; then
  copy="$work/copy"
  mkdir -p "$copy"
  if [ -d "$target" ]; then
    cp -R "$target/." "$copy/"
    target="$copy"
  else
    cp "$target" "$copy/"
    target="$copy/$(basename "$target")"
  fi
  for define in "${defines[@]}"; do
    case "$define" in [A-Za-z_]*=?*) ;; *) echo "render.sh: --define takes NAME=VALUE, not '$define'" >&2; exit 2 ;; esac
    key="${define%%=*}"; val="${define#*=}"
    found=0
    while IFS= read -r file; do
      line="$(awk -v k="$key" 'match($0, "^[ \t]*#define[ \t]+" k "[ \t]+") { print substr($0, RLENGTH + 1); f = 1; exit }
        END { exit !f }' "$file")" || continue
      old="${line%%[ 	/]*}"
      awk -v k="$key" -v v="$val" '
        match($0, "^[ \t]*#define[ \t]+" k "[ \t]+") { print substr($0, 1, RLENGTH) v; next }
        { print }' "$file" > "$file.tmp" && mv "$file.tmp" "$file"
      found=1
    done < <(find "$copy" -name '*.glsl' -type f)
    [ "$found" = 1 ] || { echo "render.sh: no '#define $key <value>' line in the shaders" >&2; exit 2; }
    # GLSL has no int to float conversion, so 21 for a float switch can fail
    # to compile. Say so only if dump fails.
    case "$old" in *[0-9].*|*.[0-9]*)
      case "$val" in *.*|*[!0-9-]*) ;; *) hint="$hint
render.sh: $key was the float $old and is now the int $val. If the error is about int and float, write $val.0" ;; esac ;;
    esac
  done
fi

if [ -z "$out" ]; then
  out="$(mktemp -d "${TMPDIR:-/tmp}/phonto-frames-$name.XXXXXX")"
fi
mkdir -p "$out"

set -- $size
sizes=$#
frames=()
for sz in $size; do
  for at in $moments; do
    if [ "$sizes" -gt 1 ]; then file="$out/$name-$sz-${at}s.png"; else file="$out/$name-${at}s.png"; fi
    if ! XDG_CONFIG_HOME="$work/config" "$phonto" dump "$target" --at "$at" --size "$sz" -o "$file"; then
      echo "render.sh: phonto dump failed at --at $at --size $sz (see the error above)$hint" >&2
      exit 1
    fi
    frames+=("$file")
    echo "$file"
  done
done

# One sheet with every moment, two to a row, each labelled with its time.
# ImageMagick 7 has `magick montage`, ImageMagick 6 only `montage`.
if [ ${#frames[@]} -gt 1 ]; then
  sheet="$out/$name-sheet.png"
  montage=""
  if command -v magick >/dev/null 2>&1; then montage="magick montage"
  elif command -v montage >/dev/null 2>&1; then montage="montage"; fi
  tile() { $montage "$@" "${frames[@]}" -tile 2x -geometry '800x450>+6+6' -background '#808080' "$sheet" 2>/dev/null; }
  if [ -z "$montage" ]; then
    echo "render.sh: no sheet, because ImageMagick is not installed. Open the frames" >&2
  elif tile -label '%t'; then
    echo "$sheet"
  elif tile; then
    echo "render.sh: the sheet has no labels, because ImageMagick found no font. Frames run left to right, as printed" >&2
    echo "$sheet"
  else
    echo "render.sh: no sheet, because ImageMagick montage failed. Open the frames" >&2
  fi
fi
