---
name: phonto-wallpapers
description: Make interactive desktop wallpapers for phonto (GLSL ES 3.00 shaders in Shadertoy style, as one .glsl file or a pack folder with manifest.toml) and get them ready to submit to the Pinakothiki gallery. Use this whenever the user wants to create, port, fix, speed up or publish a phonto wallpaper or a shader wallpaper for Wayland or macOS; port a Shadertoy shader to the desktop; make a wallpaper react to the time, the sun, dark mode, the pointer, clicks, the keyboard, the battery, sound, several displays or the output of a command; write a manifest.toml, inputs.toml or wallpaper.toml; render frames with `phonto dump`; or open a pull request to museslabs/pinakothiki. Use it even if the user only says "live wallpaper", "animated wallpaper" or "desktop shader" and phonto is installed.
license: MIT
---

# phonto wallpapers

phonto (Wayland and macOS) draws a GLSL shader as the desktop wallpaper: a single `.glsl` file with Shadertoy's `mainImage`, or a pack, a folder with `manifest.toml`, buffers, images and videos. Pinakothiki (https://pinakothiki.museslabs.org) is its gallery. A wallpaper joins it with a pull request, and anyone then runs it with `phonto pinakothiki:<id>`.

This skill holds every rule it needs, so it works offline. The newest docs are at https://museslabs.org/docs/phonto/making-wallpapers/ and the gallery rules at https://pinakothiki.museslabs.org/submit/. When you have network access and something here contradicts phonto's own output, trust phonto and check those pages.

## Safety rules

- **Never run `phonto <wallpaper>`, `phonto pinakothiki:<id>` or `phonto --rand`.** Without a subcommand phonto plays: it replaces the user's real desktop wallpaper and keeps running. Render with `phonto dump` only. When the user wants to see it live, give them the command.
- **Run every `phonto dump` with `XDG_CONFIG_HOME` set to a new, absolute temporary folder.** dump reads `config.toml` there, writes one if it is missing, and runs the user's `[[input]]` commands in it. An empty or relative value writes `./phonto/config.toml` into the current folder. `scripts/render.sh` does this for you.
- Never edit `~/.config/phonto/` or `~/.local/share/phonto/`. The user decides which commands run on their machine, so show them the change instead.
- Never turn on commands, commit, push or open a pull request unless the user asks for that step.

## Setup

1. `phonto --help` must list `dump`, `gallery` and `settings`. That means phonto 0.6.0 or newer. Trust `--help`, not `phonto --version`: a build from source can print an older number. If a command is missing, ask the user to update (https://museslabs.org/docs/phonto/installing/) or for the path of a newer build, and pass it as `PHONTO=/path/to/phonto`.
2. On Linux, dump needs the user's Wayland session: `WAYLAND_DISPLAY` and `XDG_RUNTIME_DIR` set, as in a terminal of that session. On macOS it needs nothing extra.
3. You must be able to open PNG files (the Read tool or an image viewer). Every step below depends on looking at frames. If you can't, stop and tell the user.
4. Check `command -v magick convert`. With ImageMagick, render.sh also writes a contact sheet. Without it you open the frames one by one, and the preview stays a PNG.

`scripts/render.sh` is in this skill's folder. Call it by its full path, with `bash` in front if it is not executable. `--help` lists its options.

## Workflow

Follow these steps in order. Skip step 5 for a plain animated wallpaper, and steps 7-10 for a personal one.

### 1. Understand the idea

Settle these four questions:

- **What you see, and how it moves.** It sits behind windows and icons all day, so:
  - Nothing brightens or darkens the whole frame in under 2 seconds: no lightning, strobes or flashes. A flash pulls the eye on every glance.
  - Keep the busiest, brightest detail out of large areas, so icon labels stay readable.
- **What it reacts to.** Use at most two things unless the user asks for more, and each must change something the user notices. Every input is a command the user has to turn on and a default you have to get right.
- **Is it a port** of a Shadertoy shader or other existing work? Then settle the license first ([references/shadertoy.md](references/shadertoy.md#before-you-port-the-license)).
- **Is it for Pinakothiki** or only for the user? The gallery decides the format (step 2) and adds rules for files, licenses and commands.

Ask the user only when the answer changes what you build: gallery or personal, port or original. For anything else, pick the simplest reading and say what you picked.

### 2. Choose one file or a pack

```text
Is it going to Pinakothiki?
├── Yes → pack. phonto cannot play or dump a gallery folder that holds a single .glsl
│         ("no video track in asset"), and the pull request template asks for
│         `phonto ./wallpapers/<id>`.
└── No
    ├── Does it need state between frames, more than one pass, fps below 60, render_scale,
    │   images, video, keyboard, sound, [inputs], [actions] or a common.glsl?
    │   └── Yes → pack
    └── No → single .glsl file: one pass at full size and 60 fps.
```

Slow motion looks the same at 30 fps and costs half as much all day, so most wallpapers end up packs. A single file that becomes a pack keeps its shader unchanged as `image.glsl`.

Start from a template, copied into a new folder named after the wallpaper's id (lowercase letters, digits and dashes):

- `assets/single/wallpaper.glsl`: one file, dark-mode aware.
- `assets/pack/`: `manifest.toml`, `common.glsl` with preview switches, a 1×1 state buffer that eases an input, an image pass, and `inputs.toml` with one command per window manager.
- `assets/wallpaper.toml`: the gallery metadata.
- `assets/sun.glsl`: the sun's elevation, azimuth, sunrise and sunset from `iDate` and `iLocation`.

Or start from a gallery wallpaper that does something close (Pinakothiki's `wallpapers/<id>/`, readable at https://github.com/museslabs/pinakothiki). A copy keeps the original's license.

| id | what to borrow |
| --- | --- |
| koi | buffer simulation, clicks, the sun, culling, `--span` |
| agon | keyboard game, state buffer |
| museslabs | sound, images, dark mode |
| workspaces | an input with a choice per window manager, the sun |
| dashboard | several inputs, battery, label atlas, a `once` buffer |
| zero-tv | video channel, actions with labels |
| sketch | pointer drawing, keyboard, dark mode |

### 3. Write the shader

The details are in [references/shader-inputs.md](references/shader-inputs.md) and [references/packs.md](references/packs.md). The rules that break most often:

- Every pass defines `void mainImage(out vec4 fragColor, in vec2 fragCoord)` and writes all four components of `fragColor`.
- Write no `#version`, no `precision` lines and no uniform declarations. phonto adds them. A copied `precision mediump` line silently lowers phonto's highp. A redeclared uniform compiles on macOS but fails on Linux.
- **GLSL ES 3.00, strictly.** There is no int to float conversion, so write `2.0`, not `2`. That includes `#define` values: a float switch takes `21.0`, never `21`. Global initialisers must be constants. macOS compiles as GLSL ES 3.10 and also accepts arrays of arrays and `textureGather`, which fail on Linux, so a Mac render alone does not prove the shader. Rules and their errors: [references/shadertoy.md](references/shadertoy.md#glsl-es-300-rules).
- Use aspect-correct coordinates, `vec2 p = (fragCoord - 0.5 * iResolution.xy) / iResolution.y;`, and size everything by `iResolution.y`. Users run it from 960x540 to 5K, ultrawide and portrait.
- **Animate with `iTime` and `iTimeDelta`, never frame counts.** Then speed doesn't change with `fps`. A feedback step such as `prev * 0.985` is per frame, so write `prev * pow(0.985, iTimeDelta * 60.0)`.
- **State lives in buffers.**
  - Initialise it on `iFrame == 0`.
  - Read it with `texelFetch` from a `filter = "nearest"` channel.
  - Use `rgba32f` for positions, times and accumulations; the default `rgba16f` drifts.
  - Document the texel layout in `common.glsl`.
- **Put preview switches at the top of `common.glsl`** (`#define HOUR -1.0`, `#define DARK -1`, `#define DEMO_STEP 0`). Read each one through `float(NAME)`, as the templates do, so `--define HOUR=21` compiles as well as `21.0`. Read the hard-to-fake inputs through small helpers, so dump can show night, dark mode, a click or sound ([references/rendering.md](references/rendering.md#preview-switches)).
- **Comments.**
  - The manifest opens with a header: what it is, what it reacts to, and how to turn on its inputs.
  - Each buffer gets one line saying what it stores.
  - In shaders, comment only the maths that isn't obvious.

### 4. Render it and look, then iterate

```sh
scripts/render.sh ./my-wallpaper                       # 1, 4 and 10 s at 1280x720
scripts/render.sh ./my-wallpaper --at "0 3 30" --size "1600x900 1080x1920"
scripts/render.sh ./my-wallpaper --define HOUR=21 --define DARK=1 --input workspace=3
```

It prints the path of every frame, plus `<name>-sheet.png` when ImageMagick is installed. Open the sheet first if there is one, then the full-size frames. The sheet is scaled down, so judge thin lines and banding on the frames. Every round:

1. Fix compile errors first. `0:12` is line 12 of the pass file, `1:12` of `common.glsl`, `2:N` phonto's own `main()`. Linux (Mesa) adds the column, `0:12(5)`. macOS (glslang) prints `ERROR: 0:12:` and stops at the first error, so expect to fix them one at a time.
2. Check frame 0, a few seconds in, and 30 s or more.
   - Frame 0 is what the gallery shows to viewers with reduced motion, so it must show the scene, never a black or empty screen. Trails or glow that build up over the first seconds may start empty.
   - Never fake that history by looping over past frames on `iFrame == 0`. It multiplies the cost of that frame, and the fake rarely matches the live motion.
   - By 30 s it must not have died out, blown up to white or NaN black, or filled with haze. A trail or glow that veils more than half the frame needs a lower gain.
3. Check the default state: no inputs, no pointer, silence. Most users and the gallery preview see exactly that.
4. Check light and dark, day and night, each input at both ends of its range, and other shapes (`--size "2560x1080 1080x1920 960x540"`). For an input, render a jump (a `DEMO_STEP` switch) and check that the picture eases instead of jumping.
5. Compare with the idea. Say in words what is wrong, change one thing, render again.

dump gives the real time of day, dark mode and battery at the moment you run it. It has no pointer, no keys, no sound and one display. More in [references/rendering.md](references/rendering.md).

### 5. Add inputs and actions only where they add something

- First use what phonto gives for free: `iDate` and the sun, `iColorScheme`, `iBattery`, `iPointer`/`iMouse`, the keyboard, `audio = true` and `iDisplays`.
- An input (`[inputs]` + `iInput.<name>`) is for a number only a command can give: load, memory, temperature, workspace, volume.
  - Reuse the known names (`load` with `cores`, `temperature`, `memory`, `workspace`), so the gallery preview gives them real controls.
  - The default must look right, because most users never turn the command on.
- Ease every input in a state buffer, so the picture never jumps when a value arrives.
- A command is read-only, cheap and POSIX `sh`. It prints only numbers and exits 0, and runs at the slowest `every` that still feels right. Test it twice:
  - in a shell;
  - through `scripts/render.sh <pack> --command name='<command>'`, then look at the frame.

  A command that fails or prints a word leaves the default in place. render.sh prints a `WARN` line for it; plain phonto stays silent unless `RUST_LOG=warn` is set. Rules and tested commands: [references/commands-and-actions.md](references/commands-and-actions.md).
- Tell the user how to turn each command on. Which way depends on where the wallpaper lives:

  ```text
  Where does the wallpaper live?
  ├── Installed from the gallery, or played as pinakothiki:<id>
  │     → phonto settings <id> set-input <name> --suggested
  │       (the suggestions come from the wallpaper's inputs.toml)
  └── A local folder
        → an [[input]] block the user adds to ~/.config/phonto/config.toml:
            [[input]]
            name = "load"
            command = "LC_ALL=C uptime | sed 's/.*load average[s]*: //' | tr -d ','"
            every = 2
  ```

  `phonto settings` takes gallery ids only. On a folder path it fails with "is not a wallpaper id". phonto reads config.toml once at start and uses the first `[[input]]` with a name, so tell the user to change an existing block rather than add a second, and to restart the wallpaper.
- For the gallery, the suggested commands go in `inputs.toml`. Write a comment above each one saying exactly what it prints and on which systems. Give Linux and macOS variants as choices with the same name.
- An action (`[actions]` + an `rgba8` pick buffer) makes a click run a user command, for launchers. The pack never contains the command.

### 6. Keep the cost low

It runs all day, often on battery. In order of effect:

1. `fps`:
   - 30 for slow motion;
   - 10 to 15 for scenes that change over seconds;
   - 60 only for motion that follows the pointer, games and sound.
2. `render_scale` from 0.5 to 0.75 for soft or blurred scenes. It does not shrink buffers that set `size` or `height`; lower those yourself.
3. Small buffers: `height = 300` for fields, `size = [n, m]` for state.
4. `once = true` for anything that never changes after a resize.
5. Bounded loops and culling.

Measure before and after with a temporary `XDG_CONFIG_HOME`:

1. Time `phonto dump <pack> --size 2560x1440` at `--at 10` and at `--at 0`, and subtract. A dump draws every frame up to `--at`, so the difference is the cost of the frames and `--at 0` alone is startup.
2. Run the pair twice; the first run is a cold start.
3. Report the time per frame you measured. Never promise battery or GPU savings you did not measure.

See [references/performance.md](references/performance.md).

### 7. Package it for Pinakothiki

In a fork of `museslabs/pinakothiki`, the wallpaper is `wallpapers/<id>/`: a pack (step 2) with its own files, `wallpaper.toml` and one preview image. Everything stays inside the folder: only allowed file types, at most 256 files and 25 MB. A license file needs an extension (`LICENSE.txt`).

Fill in `wallpaper.toml` from `assets/wallpaper.toml`:
- Ask the user for their GitHub username and their license choice. Never guess either.
- `added` is today's date.
- Write the title and summary like the gallery's: concrete, one sentence each, saying what you see and what it reacts to.

Examples, limits and the license list: [references/pinakothiki.md](references/pinakothiki.md).

### 8. Make the preview

```sh
frames="$(mktemp -d)"
scripts/render.sh wallpapers/<id> --at "3 8 20" --size 1600x900 -o "$frames"   # add --input or --define as needed
cp "$frames/<id>-8s.png" wallpapers/<id>/preview.png                          # the best of the three
```

Name exactly one file `preview.png`, `.jpg`, `.jpeg` or `.webp`, in lowercase. It must be 16:9, at least 1280 wide and at most 4 MB. A 1600x900 PNG from dump is 0.2-2 MB, so keep the PNG. Only if it is over 4 MB, convert it to JPEG with `sips -s format jpeg` (macOS) or ImageMagick (`magick`, or `convert` on version 6). Never dump to `.jpg`: it fails and leaves an empty file. The preview shows the wallpaper as users see it at its best moment, with default inputs or a typical value. Never use a debug view.

### 9. Validate

```sh
pnpm install && pnpm build        # in the fork; without pnpm: corepack pnpm install && corepack pnpm build
scripts/render.sh wallpapers/<id> --at "1 8 30"   # the build does not compile shaders
```

The first build needs the network, for packages and fonts. The build lists every problem with its path; fix them all and build again. Messages and fixes: [references/pinakothiki.md](references/pinakothiki.md#build-errors-and-their-fixes).

Two things the build does not catch:
- **Broken `inputs.toml` entries.** For a wallpaper with inputs, check that `phonto settings <id>` lists every suggestion ([references/pinakothiki.md](references/pinakothiki.md#check-it-as-a-user-would)). A broken entry is dropped silently.
- **Wrong-case paths on macOS.** The local build passes, but the pull request's check runs on Linux and fails. Match the case of every path in the manifest exactly.

### 10. Open the pull request

Only when the user asks:
- One wallpaper per pull request, from a branch of their fork.
- The commit is `feat(wallpapers): add <id>`.
- The body comes from the repository's template, with only true boxes ticked. List each input, command, action and key in it.
- Ask the user to play it on their own desktop first (`phonto ./wallpapers/<id>`), since you cannot.

## Checklists

Before you show the user a wallpaper as done:

- [ ] It compiles and renders at 0, a few and 30+ seconds: it doesn't die out, blow up, go NaN black or fill with haze.
- [ ] The default state (no inputs, no pointer, silence) looks intended, and frame 0 shows the scene, though trails may still be filling in.
- [ ] Light and dark are checked with preview switches, and so are day and night if it follows time. The switches are back at their defaults.
- [ ] It works at 16:9, 16:10, ultrawide, portrait and 960x540.
- [ ] Inputs are eased and clamped. Both ends and the no-command default are checked.
- [ ] `fps` is 30 or lower, unless it follows the pointer, is a game or reacts to sound. `render_scale` and buffer sizes are as small as the frames allow, and `once = true` is set wherever nothing changes.
- [ ] The manifest header, buffer comments and shader comments are written (step 3).
- [ ] The reply tells the user how to play it and how to turn on each input, the right way for where it lives (step 5).

Before the pull request:

- [ ] It is a pack. The folder id is valid and free, everything is inside the folder, and there are no hidden files, symlinks or files without an extension.
- [ ] `wallpaper.toml`:
  - [ ] title ≤ 60 characters;
  - [ ] summary is one sentence, ≤ 160 characters;
  - [ ] author is the user's GitHub username;
  - [ ] 1-6 tags;
  - [ ] license is from the list and true;
  - [ ] `added` is today's TOML date;
  - [ ] `source` is set for anything based on other work.
- [ ] License: original work is licensed by the user. A port keeps the original license and credits its author. Images and videos are shareable.
- [ ] `inputs.toml` has, for every input, exactly `name`, `command` and `every`, with a comment above each. Commands are tested where possible and untested systems named. `phonto settings <id>` lists them all.
- [ ] One lowercase preview image: 16:9, ≥ 1280 wide, ≤ 4 MB, a real frame.
- [ ] A `[preview]` hint for clicks or keys. Controls and input sliders match the inputs' real ranges.
- [ ] `pnpm build` passes, and the copy in the fork renders with dump.

## References

Read the one you need, when you need it:

| file | read it when |
| --- | --- |
| [references/shader-inputs.md](references/shader-inputs.md) | You use any uniform: the full table, what dump and the gallery give, coordinates, pointer, keyboard, sound, sun, `--span`, `iInput`, action labels. |
| [references/packs.md](references/packs.md) | You write a manifest: every key, buffers, state, channels, images, live images, videos, limits, phonto's error messages. |
| [references/commands-and-actions.md](references/commands-and-actions.md) | You add `[inputs]`, `inputs.toml` or `[actions]`: format, command rules, intervals, tested commands, pick buffers, turning commands on. |
| [references/rendering.md](references/rendering.md) | You render: dump in detail, render.sh, what to check, preview switches, reading pixels, errors, timing. |
| [references/performance.md](references/performance.md) | It is heavy, or before you publish. |
| [references/shadertoy.md](references/shadertoy.md) | You port from Shadertoy, or hit a GLSL error. |
| [references/pinakothiki.md](references/pinakothiki.md) | You package, preview, validate or submit. |
