# Rendering and looking: the feedback loop

You cannot see the user's desktop, and you must never play a wallpaper on it. You render frames to PNG files with `phonto dump` and look at them.

## Contents

- [phonto dump](#phonto-dump)
- [scripts/render.sh](#scriptsrendersh)
- [What to look at](#what-to-look-at)
- [Preview switches](#preview-switches)
- [Reading values](#reading-values)
- [Compile errors](#compile-errors)
- [Timing](#timing)
- [When dump cannot run](#when-dump-cannot-run)

## phonto dump

```sh
XDG_CONFIG_HOME="$(mktemp -d)" phonto dump ./my-pack --at 5 --size 1600x900 -o frame.png
```

- `--at` is the second of `iTime` (default 0). dump draws every frame from 0 to `--at` at the pack's `fps` (60 when uncapped), so buffers, simulations and videos evolve exactly as on screen. A long `--at` takes longer.
- `--size WxH` is the image size (default 1920x1080). It is the size before `render_scale`.
- `-o`/`--out` is required. The format follows the extension: `.png`, `.webp` or `.bmp`. Never `.jpg`: the frame has alpha, so dump fails and leaves a 0-byte file.
- `dump` takes a `.glsl` file, a pack folder (one with `manifest.toml`), its `manifest.toml`, or `pinakothiki:<id>`.
- A folder with a `.glsl` and no `manifest.toml` is not a wallpaper to phonto. `phonto <folder>` and `phonto dump <folder>` take it for a video and fail with `Error: no video track in asset`. Give phonto the `.glsl` path instead (`phonto ./embers/embers.glsl`), or make the folder a pack. render.sh renders the single `.glsl` for you and says so.
- dump has no flags for inputs. It reads `[[input]]` and `[location]` from `$XDG_CONFIG_HOME/phonto/config.toml` and runs each input command once. It writes a default config.toml there if none exists. So always give it a new, absolute temporary `XDG_CONFIG_HOME`: then it never writes to the user's config and never runs the user's own commands.
- phonto prints errors only. A command that fails or prints a word shows nothing and leaves the default, unless `RUST_LOG=warn` is set. render.sh sets it.
- The time of day, dark mode and the battery are the real ones at the moment you run it. The pointer is absent, the sound silent, the keyboard idle, one display.
- Never run `phonto <wallpaper>` without `dump`: that replaces the user's desktop wallpaper and keeps running.

## scripts/render.sh

Does the above for several moments at once, with a temporary config:

```sh
scripts/render.sh ./my-pack                              # 1, 4 and 10 s at 1280x720
scripts/render.sh ./my-pack --at "0 2 8 30" --size 1600x900 -o /tmp/frames
scripts/render.sh ./my-pack --input load="3.5 2 1" --input workspace=3
scripts/render.sh ./my-pack --command busy='LC_ALL=C uptime | ...'
scripts/render.sh ./my-pack --location 64.1,-21.9 --define HOUR=21.5
PHONTO=/path/to/phonto scripts/render.sh ./my-pack
```

It writes `OUT/<name>-<seconds>s.png` per moment. Without `-o`, OUT is a new folder under `$TMPDIR` or `/tmp`, so frames never land in a repository. The script prints every path. `--size "1600x900 1080x1920"` renders each moment at each size (`OUT/<name>-<WxH>-<seconds>s.png`).

With two or more frames and ImageMagick installed, it also writes `OUT/<name>-sheet.png`, two frames per row. When it makes no sheet, or a sheet without labels, it prints one line saying why. Then open the frames in the order printed.

Look at the sheet first for the overall picture, then at single frames. The sheet is scaled down: judge thin lines, small text, dither and banding only on full-size frames or 1:1 crops (`magick frame.png -crop 640x360+960+540 +repage crop.png`). ImageMagick 6, as on Debian and Ubuntu, has no `magick`: write `convert` instead.

It warns when you give an input the wallpaper does not declare, because phonto ignores it without a word. When you give the same input twice, the last value wins.

`--define` renders a copy with `#define NAME VALUE` replaced in every `.glsl` file; the wallpaper itself is never changed. It fails if no such `#define` line exists. A define keeps the type you write: write `21.0` for a float switch, because GLSL has no int to float conversion and `HOUR >= 0.0` with `HOUR` set to `21` does not compile. Switches read through `float()`, as below, take both.

Open the PNGs with your image-viewing tool (the Read tool in Claude Code). If you cannot view images, tell the user where the frames are and ask them to look before you go on.

## What to look at

Every round, check:

- **Several moments.** `--at 0` (or 0.1): the first frame, which the gallery shows with reduced motion. A few seconds: motion has started. 30-60 s: a simulation has settled, nothing has blown up, faded to black or saturated to white. Compare two nearby moments to see that it moves, and how much.
- **The default state.** No inputs set, no pointer, silence, no keys. This is what most users and the gallery see.
- **Each input at its extremes**, and the "no reading" sentinel.
- **Light and dark**, if it reads `iColorScheme`. **Day, dusk and night**, if it follows the time or the sun. **On battery and charging**, if it reads `iBattery`. Use preview switches.
- **Shapes.** Render 1600x900 (16:9), 2560x1080 (ultrawide), 1280x800 (16:10) and 1080x1920 (portrait). Nothing important cut off, nothing stretched.
- **Small sizes.** 960x540: the gallery canvas is small. Thin lines and small text must still read.
- **Banding and noise.** Smooth gradients band in an `rgba8` buffer; add a little dither (`hash(fragCoord) / 255.0`).
- **Comfort.** It is a wallpaper: calm enough to work in front of all day, readable icons on top, no flashing, no fast full-screen motion.

## Preview switches

What dump cannot fake (the hour, dark mode, a click, the pointer, sound, a second display), you fake with `#define` switches at the top of `common.glsl`. The gallery wallpapers do this: `HOUR_OVERRIDE` (koi), `HOUR` (workspaces), `DEMO` (museslabs, dashboard), `DEMO_TAPE` and `DEMO_CLICK` (zero-tv).

```glsl
// Preview switches, for `phonto dump`. Leave them at their defaults.
// HOUR: 0 to 24 shows that hour; -1 follows the clock and the sun.
#define HOUR -1.0
// DARK: 0 light, 1 dark; -1 follows the desktop.
#define DARK -1
// DEMO_POINTER: 1 puts the pointer at the middle and presses at 2 s.
#define DEMO_POINTER 0

float hourNow() { float h = float(HOUR); return h >= 0.0 ? h : iDate.w / 3600.0; }
float darkMode() { float d = float(DARK); return d >= 0.0 ? d : iColorScheme; }
vec4 pointer() {
#if DEMO_POINTER
    return vec4(0.5 * iImageResolution.xy, 1.0, iTime > 2.0 && iTime < 2.3 ? 1.0 : 0.0);
#else
    return iPointer;
#endif
}
```

Then route every read through these helpers and render with `scripts/render.sh ./my-pack --define HOUR=20.5 --define DARK=1`.

- A switch is a `#define NAME value` line, alone on its line. The script and the gallery preview's `defines` both match `#define NAME <anything>` and replace the value.
- Ship them at their defaults (follow the real input). A switch can also be a feature for users, like museslabs' `THEME`. Then say so in the manifest comment, and the gallery can show a variant with `[preview] defines = { THEME = "3" }`.
- `iMouse` is harder to fake than `iPointer`: write the click logic against a helper that returns a fake `vec4` in the same Shadertoy format (`z` > 0 while held, `w` > 0 on the click frame).
- Inputs: `--input` gives a value from frame 0, and a state buffer starts at its target on `iFrame == 0`, so a dump never shows a change arriving. To check that the picture eases instead of jumping, add a step switch and render moments around the step:

  ```glsl
  // DEMO_STEP: 1 replaces the load with a step from idle to busy at 10 s and back at 60 s.
  #define DEMO_STEP 0
  float loadNow() {
  #if DEMO_STEP
      return iTime > 10.0 && iTime < 60.0 ? 4.0 : 0.2;
  #else
      return iInput.load.x;
  #endif
  }
  ```

  `scripts/render.sh ./my-pack --define DEMO_STEP=1 --at "9.9 10.2 12 30 59.9 60.3 70"`.

## Reading values

To check a number instead of a picture:

- Make a switch that draws the buffer or the value on screen (a bar, a colour), then render.
- Read a pixel of a frame with ImageMagick: `magick frame.png -format '%[pixel:p{20,30}]' info:` (y counts from the top in the PNG; `convert` on ImageMagick 6).
- Render a debug pass: temporarily point `[image] shader` at a small `debug.glsl` that shows `texelFetch(iChannel0, ...)` scaled to 0-1. Remove it afterwards.

## Compile errors

dump stops at the first pass that does not compile. On macOS:

```text
Error: interactive wallpaper `my-pack`
Caused by:
    0: compile pass `state` (0:N is line N of .../state.glsl, 1:N of .../common.glsl, 2:N is phonto's main())
    1: ERROR: 1:38: '' :  syntax error, unexpected RIGHT_BRACE
```

`1:38` is line 38 of `common.glsl`. The first number names the file, as the `compile pass` line lists.

- macOS (glslang) gives no column and stops at the first error. Fix it and render again until the pass compiles.
- Linux with Mesa writes `shader compile failed: 1:38(1): error: ...`, with the column in brackets.
- After `Metal rejected the translated shader` (macOS), the line numbers are in the generated Metal code, not in your files.
- After `--define`, the paths name a deleted copy. The line numbers still match your files.

The usual causes are in [shadertoy.md](shadertoy.md#glsl-es-300-rules) (int and float mixed, missing `;`, a redeclared uniform, a name that is a keyword).

phonto compiles with the GPU driver on Linux, with glslang and SPIRV-Cross on macOS, and the gallery compiles with the browser's WebGL 2. Strict, standard GLSL ES 3.00 compiles in all three. If a frame is black or wrong without an error, suspect uninitialised variables, division by zero, `pow` or `sqrt` of a negative, `normalize(vec2(0))`, or NaN stored in a buffer (it never goes away: guard writes with `if (any(isnan(v))) v = fallback;`).

## Timing

dump is not a profiler, but its time compares two versions of the same wallpaper:

```sh
time XDG_CONFIG_HOME="$(mktemp -d)" phonto dump ./my-pack --at 0 --size 2560x1440 -o /tmp/a.png
time XDG_CONFIG_HOME="$(mktemp -d)" phonto dump ./my-pack --at 20 --size 2560x1440 -o /tmp/b.png
```

The difference is the cost of `20 × fps` frames at that size. Divide by the frame count for a rough time per frame, and compare before and after a change. On the user's integrated GPU it can be much slower than on yours. See [performance.md](performance.md).

## When dump cannot run

- `phonto: command not found`, or `phonto --help` lists no `gallery` and `settings` commands: phonto is missing or older than 0.6.0. Ask the user to install or update it (https://museslabs.org/docs/phonto/installing/), or for the path of a newer build (`PHONTO=/path scripts/render.sh ...`).
- Linux: `connect to Wayland display ... Could not find wayland compositor`. dump needs a GL context from the user's Wayland session: `WAYLAND_DISPLAY` and `XDG_RUNTIME_DIR` set, as in a terminal of that session. Plain SSH and containers have neither.
- No way to render: write the shader with extra care, keep it simple, and ask the user to run the render script and send you the frames, or to describe what they see.
