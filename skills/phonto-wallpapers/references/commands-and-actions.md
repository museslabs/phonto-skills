# Inputs, commands and actions

How a wallpaper reads numbers from the user's commands, and runs the user's commands on a click. Newest version online: https://museslabs.org/docs/phonto/commands-and-actions/ and https://museslabs.org/docs/phonto/wallpaper-settings/

## Contents

- [Telling the user how to turn a command on](#telling-the-user-how-to-turn-a-command-on)
- [The trust model](#the-trust-model)
- [Declaring inputs](#declaring-inputs)
- [inputs.toml: suggesting commands](#inputstoml-suggesting-commands)
- [Rules for a suggested command](#rules-for-a-suggested-command)
- [Intervals](#intervals)
- [Known names and tested commands](#known-names-and-tested-commands)
- [Testing a command](#testing-a-command)
- [Actions](#actions)

## Telling the user how to turn a command on

Never edit the user's `config.toml` or settings yourself unless they ask: each command runs as them every few seconds, all day. Give them the commands. Which ones depends on how phonto knows the wallpaper:

```text
Where does the wallpaper live?
├── Installed from the gallery, or played as pinakothiki:<id>
│     → phonto settings <id> ...           (below)
└── A local folder or .glsl file, including your own work in progress
      → [[input]] and [[action]] blocks in ~/.config/phonto/config.toml (below)
```

`phonto settings` takes gallery ids only. Given a path, such as `phonto settings ./desk-rain`, it fails with "is not a wallpaper id". So never give it for a wallpaper that is not in the gallery yet.

A gallery wallpaper (replace `<id>`):

```sh
phonto settings <id>                                   # what it reads, and the suggestions
phonto settings <id> set-input busy --suggested        # copy a suggestion from inputs.toml
phonto settings <id> set-input workspace --suggested --pick 2
phonto settings <id> set-input busy --command "..." --every 5
phonto settings <id> set-action browser --label Firefox --command firefox
phonto settings <id> edit                              # everything, in $VISUAL/$EDITOR
phonto settings <id> reset
```

A local wallpaper: the user adds these blocks to `~/.config/phonto/config.toml` (`$XDG_CONFIG_HOME/phonto/config.toml` if that is set) and restarts the wallpaper, because phonto reads the file only when it starts:

```toml
[[input]]
name = "load"        # the name in the pack's [inputs]
command = "LC_ALL=C uptime | sed 's/.*load average[s]*: //' | tr -d ','"
every = 2            # seconds between runs

[[action]]
name = "browser"     # a name in the pack's [actions] names
label = "Firefox"    # optional: the text the wallpaper shows
command = "firefox"  # optional: without it, a click does nothing
```

- `[[input]]` needs exactly `name`, `command` and `every`. `[[action]]` needs `name`, and `label` and `command` are optional. A missing or extra key, or two `[[action]]` blocks with one name, stops phonto with an error before it starts.
- phonto uses the first `[[input]]` with a name. If the file already has one for that name, tell the user to change it instead of adding a second.
- A block in config.toml applies to every wallpaper that declares that name.

## The trust model

A pack can come from the internet, so it never runs anything. It only names what it reads (`[inputs]`) and where its click targets are (`[actions]`). The user turns on each command, for one gallery wallpaper (`phonto settings <id>`, stored in `~/.config/phonto/wallpapers/<id>.toml`) or for all wallpapers (`[[input]]` and `[[action]]` in `config.toml`). The wallpaper's settings win over config.toml.

Consequences for you:

- The wallpaper must look good and make sense with no command at all. Most people never turn one on, and the gallery preview runs on defaults and sliders.
- Never write commands into the manifest; there is no key for it.

## Declaring inputs

```toml
[inputs]
load = [0.0, 0.0, 0.0]   # a list of 2-4 numbers is a vec2-vec4; here vec3
busy = 0.0               # one number is a float
```

- At most 16 inputs.
- Names: letters, digits and `_`, starting with a letter, no `gl_` prefix, no `__`. They become `iInput.load`, `iInput.busy`.
- The default is the value until a command prints one, and forever for most users. Pick a default that looks right, or that means "no reading" and switches to a demo or a neutral look (dashboard: 0 means no command yet, so it plays a demo drive).
- A command that prints fewer numbers than the input has leaves the others unchanged. Extra numbers are ignored.

## inputs.toml: suggesting commands

A Pinakothiki wallpaper that reads inputs ships `inputs.toml` next to its manifest. It only suggests. `phonto settings <id>` lists the suggestions, `phonto settings <id> edit` shows them commented out, and `set-input <name> --suggested [--pick N]` copies one.

```toml
# The commands of rain-on-glass. phonto never turns them on by itself:
#
#   phonto settings rain-on-glass                             # what it reads
#   phonto settings rain-on-glass set-input busy --suggested  # turn one on
#   phonto settings rain-on-glass edit                        # all, in your editor

# How busy the processor is: the load average of the last minute for each
# core, 0 when idle and 1 when every core is busy. Linux and macOS.
[[input]]
name = "busy"
command = "LC_ALL=C uptime | sed 's/.*load average[s]*: //' | tr -d ',' | awk -v n=\"$(getconf _NPROCESSORS_ONLN)\" '{ print $1 / n }'"
every = 2
```

Rules that phonto enforces (a broken entry is skipped silently, so the user just sees no suggestion):

- Each entry is `[[input]]` with exactly `name`, `command` and `every`. All three are required. Any other key makes phonto skip the entry.
- `every` is seconds between runs, a number above 0.
- The comment lines directly above `[[input]]`, with no blank line in between, belong to that entry. `edit` shows them with it. The comment at the top of the file, after a blank line, belongs to no entry; the gallery page shows the whole file.
- Several entries with the same `name` are choices. `--pick 1` is the first in the file. Name the system or window manager in the first comment line of each. The pick numbers count only valid entries, so check them with `phonto settings <id>` instead of listing them in a comment.
- Only entries for names in `[inputs]` are shown.

## Rules for a suggested command

A reviewer reads every command, and a user runs it every few seconds all day. Each command must be:

- **Read-only and safe.** No writes outside a cache file of its own, no `sudo`, no installs, no deleting, no killing processes, no reading secrets (keys, tokens, browser data, mail content), no `eval` or piping downloaded text to a shell.
- **Cheap.** A few small programs, no heavy startup (no `python`, `node` or `osascript` every 0.2 s), no full-disk scans, bounded runtime.
- **Honest.** The comment above it says exactly what it prints, the unit and range, which systems it works on, and if it uses the network, which service it contacts and what that service learns (at least the user's IP address).
- **POSIX sh.** phonto runs `sh -c '<command>'`. On Debian and Ubuntu `sh` is dash, not bash: no `[[ ]]`, arrays, `$'...'`, `echo -e`, `<<<`, `source`. Escape inner double quotes as `\"` in TOML.
- **Locale-proof.** Prefix parsers with `LC_ALL=C` (`uptime` prints `0,52` in some locales).
- **Numbers only on stdout.** phonto reads 1 to 4 numbers separated by spaces, commas or brackets (a JSON list works; `true`/`false` count as 1/0). Any other word fails the whole reading. Strip units: `tr -dc '0-9.-'` or `awk '{ print $2 }'`.
- **Exit 0 when it worked.** A non-zero exit keeps the last value and logs a warning, which phonto prints only with `RUST_LOG=warn`. Watch pipelines: `grep -c` exits 1 when it counts 0, so use `awk '/x/ { n++ } END { print n + 0 }'`.
- **Not dependent on the working directory.** Input commands start wherever phonto started. Use absolute paths or `$HOME`.
- **Explicit when it fails.** For "not available", print a sentinel the shader understands (dashboard prints `-1` for memory without a source, `0` for no temperature sensor) instead of a fake reading.
- **Bounded.** A command that runs longer than its interval is killed with everything it started, at least 1 s and at most 10 s after it started.

Systems: prefer one command that works on Linux and macOS (`uptime`, `getconf`, `date`). Where they differ, give one entry per system with the same name, as choices, and name the system in the comment. A single command that branches with `if [ -r /proc/meminfo ]; then ...; elif command -v memory_pressure ...` is also acceptable (dashboard memory) when it stays readable.

Do not use a command for what phonto already gives: the time (`iDate`), the battery (`iBattery`), dark mode (`iColorScheme`), sound (`iAudio`), the displays (`iDisplays`).

## Intervals

phonto runs each command every `every` seconds (at least 0.1 s) while the wallpaper plays. It stops while the wallpaper is paused: on battery with a battery pause, and on macOS also while windows cover it. Each run costs a fork of `sh` and its programs, all day. Pick the slowest interval that still feels right.

| what | `every` |
| --- | --- |
| workspace, focused window (the view must follow a switch) | 0.2 |
| volume, playing or paused | 1 |
| load average | 2 |
| memory, temperature | 5 |
| unread count from local files | 30-60 |
| anything over the network (weather, feeds) | 600-1800 |
| constants (cores, RAM size) | 3600 |

`dump` runs each command once.

## Known names and tested commands

Reuse these names and units when they fit. The gallery preview has built-in controls for them, and a user's config entry then works for every wallpaper that uses the same name.

| name | value | preview control |
| --- | --- | --- |
| `load` | vec3: 1, 5 and 15 minute load averages | slider 0-6. All three follow it, with time constants of 1.5, 5 and 15 seconds, and `cores` becomes 4. |
| `cores` | number of cores; default 0 means unknown | none; only the load control sets it |
| `temperature` | hottest CPU sensor in °C, 0 without one | slider 30-95 |
| `memory` | memory in use, percent 0-100, -1 without a source | slider 5-100 |
| `workspace` | number of the focused workspace, from 1 | buttons 1-6 |

- `load` per core is `load.x / cores`. Many users turn on `load` but not `cores`, so treat `cores <= 0` as unknown: assume 4, as the preview does, or divide by `max(cores, 1.0)`, as the dashboard does.
- Every float input that is not one of these five gets a slider from 0 to 100, unless `[preview.inputs.<name>]` in wallpaper.toml sets `label`, `min`, `max`, `step` and `value`. `[preview] controls` picks only the built-in controls; it does not hide these sliders.
- A vec2-vec4 input other than `load` gets no control and keeps its default in the preview.

Commands that gallery wallpapers ship (dashboard/inputs.toml, workspaces/inputs.toml):

```toml
# load: Linux and macOS
command = "LC_ALL=C uptime | sed 's/.*load average[s]*: //' | tr -d ','"
every = 2

# cores: Linux and macOS
command = "getconf _NPROCESSORS_ONLN"
every = 3600

# workspace: Hyprland / Sway / niri / AeroSpace (macOS) / yabai (macOS)
command = "hyprctl activeworkspace -j | jq .id"
command = "swaymsg -t get_workspaces | jq '.[] | select(.focused).num'"
command = "niri msg -j workspaces | jq '.[] | select(.is_focused).idx'"
command = "aerospace list-workspaces --focused"
command = "yabai -m query --spaces --space | jq .index"
every = 0.2
```

- `aerospace list-workspaces --focused` prints the workspace's name, so it gives a number only for numbered workspaces. Say so in its comment.
- Hyprland gives a negative id for a special workspace, and Sway -1 for a workspace without a number. Treat `workspace < 1` as "keep the view where it is".

`memory` (Linux `/proc/meminfo`, macOS `memory_pressure`) and `temperature` (Linux hwmon and thermal zones) are long; copy them from Pinakothiki's `wallpapers/dashboard/inputs.toml`.

Other commands for Linux, unverified. Test them on the user's system before you suggest them:

```toml
# Output volume from 0 to 1, 0 when muted. Linux with PipeWire (wpctl).
command = "wpctl get-volume @DEFAULT_AUDIO_SINK@ | awk '{ print ($3 == \"[MUTED]\") ? 0 : $2 }'"
every = 1

# 1 while a media player plays, else 0. Linux with playerctl (MPRIS).
command = "playerctl status 2>/dev/null | awk '/Playing/ { n++ } END { print n + 0 }'"
every = 1
```

On macOS, `osascript -e 'output volume of (get volume settings)'` prints the volume from 0 to 100. It starts a heavy process, so use `every = 2` or more.

## Testing a command

1. Run it in a shell on the user's system and check it prints only numbers: `sh -c '<command>'; echo "exit=$?"`. If `dash` exists, also `dash -c '<command>'`.
2. Run it with the wallpaper: `scripts/render.sh <pack> --command name='<command>'`. A `WARN` line naming the input means phonto rejected the output and rendered the default. Also render with `--input name=<extreme values>` (0, the maximum, a sentinel like -1) and with no input at all (the default).
3. Check that the TOML string survives: the escaped command in `inputs.toml` must be the command you tested.
4. For the full user path, see [pinakothiki.md](pinakothiki.md#check-it-as-a-user-would): `phonto settings <id>` against a local copy of the gallery.

For a command you cannot run (another OS, another window manager), say so in the pull request and in your report to the user.

## Actions

A click runs the action under the pointer. The pack says where each action is; the user gives the command and the label.

```toml
# The number of the action at each pixel, for clicks. The targets never
# move, so it draws once.
[[buffer]]
name = "pick"
shader = "pick.glsl"
format = "rgba8"     # required for the actions buffer
once = true          # only if the targets never move
height = 360         # optional: low resolution is enough for click targets

[actions]
buffer = "pick"
names = ["browser", "terminal"]   # 1 to 255 names: letters, digits, _ and -
```

```glsl
// pick.glsl: the left half is action 1 (browser), the right half action 2.
void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    int action = fragCoord.x < iResolution.x * 0.5 ? 1 : 2;   // 0 = no action
    fragColor = vec4(float(action) / 255.0, 0.0, 0.0, 1.0);
}
```

- The red channel holds the action number divided by 255. 1 is the first name; 0 is none.
- phonto reads the pixel under the pointer in the last frame on screen when the left button goes down, then runs the command. The image pass gets the same click in `iMouse`, so show feedback (zero-tv slides the tape into the VCR).
- If the targets move (a tape slides out on hover), drop `once` and draw the targets where they are now. Compute target shapes in `common.glsl` so the pick pass and the image pass agree exactly.
- On Wayland the cursor becomes a hand over an action. On macOS only clicks on the desktop count.
- A click on an action without a command does nothing. phonto names the actions without a command only with `RUST_LOG=info`.
- Labels: draw them with `iActionLabel()` (see [shader-inputs.md](shader-inputs.md#action-labels)). Use `iActionHasCommand()` to dim targets that do nothing. Show a sensible default for an empty label (zero-tv shows the tape's name from its video).
- The user's command runs with `sh -c` in their home folder, in a new session, so the program keeps running after phonto stops. On macOS, `open -a Safari` starts an app.
- For the gallery preview, give example labels and commands in wallpaper.toml: `[preview.actions.browser]` with `label` and `command`. The preview only shows the command; it never runs it.
