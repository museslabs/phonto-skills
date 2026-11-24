---
name: phonto-wallpapers
description: Make interactive desktop wallpapers for phonto (GLSL ES 3.00 shaders in Shadertoy style, as one .glsl file or a pack folder with manifest.toml) and get them ready to submit to the Pinakothiki gallery. Use this whenever the user wants to create, port, fix, speed up or publish a phonto wallpaper or a shader wallpaper for Wayland or macOS; port a Shadertoy shader to the desktop; make a wallpaper react to the time, the sun, dark mode, the pointer, clicks, the keyboard, the battery, sound, several displays or the output of a command; write a manifest.toml, inputs.toml or wallpaper.toml; render frames with `phonto dump`; or open a pull request to museslabs/pinakothiki. Use it even if the user only says "live wallpaper", "animated wallpaper" or "desktop shader" and phonto is installed.
license: MIT
---

# phonto wallpapers

phonto (Wayland and macOS) draws a GLSL shader as the desktop wallpaper: a single `.glsl` file with Shadertoy's `mainImage`, or a pack, a folder with `manifest.toml`, buffers, images and videos. It can react to the time and the real sun, dark mode, the pointer and clicks, the keyboard, the battery, sound, the layout of the displays, and numbers printed by commands the user turns on. A click can run a user command. Pinakothiki (https://pinakothiki.museslabs.org) is the gallery; a wallpaper joins it with a pull request, and then anyone runs it with `phonto pinakothiki:<id>`.

This skill works offline. The newest docs are at https://museslabs.org/docs/phonto/making-wallpapers/ (and `packs`, `shader-inputs`, `commands-and-actions`, `images-and-videos`, `publishing`), and the gallery rules at https://pinakothiki.museslabs.org/submit/. If you have network access and something here seems out of date, check them.

## Safety rules

- **Never run `phonto <wallpaper>`** (play mode, no subcommand). It replaces the user's real desktop wallpaper and keeps running. Render with `phonto dump` only. When the user wants to see it live, give them the command to run themselves.
- **Run phonto with a temporary `XDG_CONFIG_HOME`.** `dump` reads `config.toml` there, creates one if it is missing, and runs the `[[input]]` commands in it. `scripts/render.sh` does this for you.
- Do not edit the user's `~/.config/phonto/` (config.toml, wallpaper settings) or `~/.local/share/phonto/` unless they ask.
- Do not turn on commands for the user, push, or open a pull request without being asked.

## Setup

1. Find phonto 0.6.0 or newer: `phonto --help` must list the `gallery` and `settings` commands. Trust that over `phonto --version`, which a development build can print wrong. If they are missing, phonto is older; ask the user to update (https://museslabs.org/docs/phonto/installing/) or for the path of a newer build, and pass it as `PHONTO=/path/to/phonto`.
2. On Linux, `dump` needs the user's Wayland session (`WAYLAND_DISPLAY` set). On macOS it needs nothing extra.
3. Note what you can use to look at images (your file viewer or the Read tool). The whole method depends on looking at frames.

`scripts/render.sh` is in this skill's folder. Call it by its full path (with `bash` in front if it is not executable). `--help` lists its options.

## Workflow

Follow these steps in order. Skip 5 for a plain animated wallpaper, and 7-10 for a personal one.

### 1. Understand the idea

Pin down, with the user if it is not clear:

- What you see, and how it moves. A wallpaper sits behind windows and icons all day: calm motion, no flashing, readable icons on top.
- What it reacts to, if anything, and why that adds something. Most good wallpapers react to one or two things.
- Is it a port of a Shadertoy shader or other existing work? Then read its license first ([references/shadertoy.md](references/shadertoy.md#before-you-port-the-license)).
- Is it for Pinakothiki or only for the user? The gallery adds rules about files, licenses and commands.

### 2. Choose one file or a pack

A single `.glsl` file: one pass at full size, 60 fps, nothing else. Choose a pack as soon as you need state between frames, more than one pass, a lower fps or `render_scale`, images, video, keyboard, sound, `[inputs]`, `[actions]` or a `common.glsl`. Most wallpapers are packs, if only for `fps = 30`.

Start from a template, copied into a new folder named after the wallpaper's id (lowercase, digits, dashes):

- `assets/single/wallpaper.glsl`: one file, dark-mode aware.
- `assets/pack/`: `manifest.toml`, `common.glsl` with preview switches, a 1×1 state buffer that eases an input, an image pass, and `inputs.toml` with one command per window manager.
- `assets/wallpaper.toml`: the gallery metadata.
- `assets/sun.glsl`: the sun's elevation, azimuth, sunrise and sunset from `iDate` and `iLocation`.

Or start from a gallery wallpaper that does something close (Pinakothiki's `wallpapers/<id>/`, readable at https://github.com/museslabs/pinakothiki): koi (buffer simulation, clicks, the sun, culling, `--span`), agon (keyboard game, state buffer), museslabs (sound, images, dark mode), workspaces (input with a choice per window manager, the sun), dashboard (several inputs, battery, label atlas, `once` buffer), zero-tv (video channel, actions with labels), sketch (pointer drawing, keyboard, dark mode). A copy keeps the original's license.

### 3. Write the shader

The essentials (details in [references/shader-inputs.md](references/shader-inputs.md) and [references/packs.md](references/packs.md)):

- `void mainImage(out vec4 fragColor, in vec2 fragCoord)` in every pass. No `#version`, no precision lines, no uniform declarations: phonto adds them.
- Strict GLSL ES 3.00: float literals (`2.0`, not `2`), every variable initialised, no non-constant global initialisers ([references/shadertoy.md](references/shadertoy.md#glsl-es-300-rules)).
- Aspect-correct coordinates: `vec2 p = (fragCoord - 0.5 * iResolution.xy) / iResolution.y;`. Size everything relative to `iResolution.y`; it must work from a small browser canvas to 5K, ultrawide and portrait.
- Animate with `iTime` and `iTimeDelta`, never with frame counts, so speed does not depend on fps.
- State lives in buffers: initialise on `iFrame == 0`, read with `texelFetch` from a `filter = "nearest"` channel, use `rgba32f` for positions and times. Document the texel layout in `common.glsl`.
- Put preview switches at the top of `common.glsl` (`#define HOUR -1.0`, `#define DARK -1`, `#define DEMO 0`) and read the hard-to-fake inputs through small helpers, so you can render night, dark mode, a click or sound with dump ([references/rendering.md](references/rendering.md#preview-switches)).
- Comment like the gallery packs: a header in the manifest saying what it is and how to use it, a comment on each buffer, plain comments in the shaders.

### 4. Render it and look, then iterate

```sh
scripts/render.sh ./my-wallpaper                       # 1, 4 and 10 s, 1280x720, a labelled sheet
scripts/render.sh ./my-wallpaper --at "0 3 30" --size "1600x900 1080x1920"
scripts/render.sh ./my-wallpaper --define HOUR=21 --define DARK=1 --input load="3 2 1"
```

It prints the path of every frame (in a new temporary folder unless you pass `-o`). Open the sheet, then the full-size frames: the sheet is scaled down, so judge thin lines and banding on the frames. Every round:

1. Fix compile errors first. `0:12(5)` is line 12 column 5 of the pass file, `1:12` of the common file.
2. Check several moments: frame 0 (the gallery shows it with reduced motion), a few seconds in, and 30 s or more for anything that evolves. It must neither die out nor blow up.
3. Check the default state: no inputs, no pointer, silence. That is what most users and the gallery preview see.
4. Check light and dark, day and night, each input at its extremes, and other shapes (`--size "2560x1080 1080x1920 960x540"`). For an input, also render a step (a `DEMO_STEP` switch) to see that the picture eases instead of jumping.
5. Compare with the idea. Say what is wrong in words, change one thing, render again.

`dump` gives the real time of day, dark mode and battery at the moment you run it, no pointer, no keys, no sound and one display. More in [references/rendering.md](references/rendering.md).

### 5. Add inputs and actions only where they add something

- First use what phonto gives for free: `iDate` and the sun, `iColorScheme`, `iBattery`, `iPointer`/`iMouse`, the keyboard, `audio = true`, `iDisplays`.
- An input (`[inputs]` + `iInput.<name>`) is for a number only a command can give: load, memory, temperature, workspace, volume. Reuse the known names (`load`, `cores`, `temperature`, `memory`, `workspace`) so the gallery preview gets real controls. The default must look right, because most users never turn the command on.
- Ease every input in a state buffer; never let the picture jump when a value arrives.
- Suggest commands in `inputs.toml` (gallery only). Each one: read-only, cheap, POSIX `sh`, prints only numbers, exits 0, a comment above it that says exactly what it prints and on which systems, Linux and macOS variants as choices with the same name, and the slowest `every` that still feels right. Test every command you can in a shell, and with `--command`. Rules and tested commands: [references/commands-and-actions.md](references/commands-and-actions.md).
- An action (`[actions]` + an `rgba8` pick buffer) makes a click run a user command, for launchers. The pack never contains the command.

### 6. Keep the cost low

It runs all day, often on battery. In order of effect: lower `fps` (30 for slow motion, less for very slow change), `render_scale` below 1 for soft scenes, small buffers (`height = 300` for fields, `size = [n, m]` for state), `once = true` for anything static, bounded loops and culling. Time a dump at 2560x1440 before and after. See [references/performance.md](references/performance.md).

### 7. Package it for Pinakothiki

In a fork of `museslabs/pinakothiki`, the wallpaper is `wallpapers/<id>/` with its own files, `wallpaper.toml` and one preview image. Everything inside the folder; allowed file types only; at most 256 files and 25 MB.

Fill in `wallpaper.toml` from `assets/wallpaper.toml`. Ask the user for their GitHub username and their license choice. Write the title and summary like the gallery's: concrete, one sentence, what you see and what it reacts to. Examples, limits and the license list: [references/pinakothiki.md](references/pinakothiki.md).

### 8. Make the preview

```sh
frames="$(mktemp -d)"
scripts/render.sh wallpapers/<id> --at "3 8 20" --size 1600x900 -o "$frames"     # add --input or --define as needed
magick "$frames/<id>-8s.png" -quality 88 wallpapers/<id>/preview.webp            # the best moment; or cp to preview.png
```

One file named `preview.png`, `.jpg`, `.jpeg` or `.webp`, 16:9, at least 1280 wide, at most 4 MB. It shows the wallpaper as users see it, at its best moment: default inputs or a typical value, never a debug view.

### 9. Validate

```sh
pnpm install && pnpm build        # in the fork, with its own node_modules; the pull request runs the same check
scripts/render.sh wallpapers/<id> --at "1 8 30"   # the build does not compile shaders, so render the copy too
```

The build lists every problem with its path. Fix them all and build again. Messages and fixes: [references/pinakothiki.md](references/pinakothiki.md#build-errors-and-their-fixes). For a wallpaper with inputs, also check that `phonto settings` reads `inputs.toml` ([references/pinakothiki.md](references/pinakothiki.md#check-it-as-a-user-would)).

### 10. Open the pull request

When the user asks: one wallpaper per pull request, from a branch of their fork, commit `feat(wallpapers): add <id>`, the body from the repository's template with only true boxes ticked. Ask the user to play it on their own desktop first (`phonto ./wallpapers/<id>`), since you cannot. List each input, command, action and key in the body.

## Checklists

Before you show the user a wallpaper as done:

- [ ] It compiles and renders at 0, a few and 30+ seconds without dying out, blowing up or NaN black.
- [ ] The default state (no inputs, no pointer, silence) looks intended.
- [ ] Light and dark, and day and night if it follows time, all checked with preview switches; the switches are back at their defaults.
- [ ] It works at 16:9, 16:10, ultrawide, portrait and 960x540.
- [ ] Inputs are eased and clamped; extremes and the no-command default checked.
- [ ] `fps`, `render_scale`, buffer sizes and `once` are as low as the look allows.
- [ ] Comments in the manifest and shaders say what each part is.

Before the pull request:

- [ ] Folder id valid and free; everything inside it; no hidden files, no symlinks, no paths outside.
- [ ] `wallpaper.toml`: title ≤ 60, summary one sentence ≤ 160, author is the user's GitHub username, 1-6 tags, license from the list and true, `added` a TOML date, `source` for anything based on other work.
- [ ] License: original work licensed by the user; a port keeps the original license and credits its author; images and videos shareable.
- [ ] `inputs.toml` for every input: exactly `name`, `command`, `every`; a comment above each; tested where possible; untested systems named.
- [ ] One preview image, 16:9, ≥ 1280 wide, ≤ 4 MB, a real frame.
- [ ] `[preview]` hint for clicks or keys; controls and input sliders sensible.
- [ ] `pnpm build` passes and the copy in the fork renders with dump.

## References

Read the one you need, when you need it:

| file | read it when |
| --- | --- |
| [references/shader-inputs.md](references/shader-inputs.md) | You use any uniform: the full table, what dump and the gallery give, coordinates, pointer, keyboard, sound, sun, `--span`, `iInput`, action labels. |
| [references/packs.md](references/packs.md) | You write a manifest: every key, buffers, state, channels, images, live images, videos, limits, phonto's error messages. |
| [references/commands-and-actions.md](references/commands-and-actions.md) | You add `[inputs]`, `inputs.toml` or `[actions]`: format, command rules, intervals, tested commands, pick buffers. |
| [references/rendering.md](references/rendering.md) | You render: dump in detail, render.sh, what to check, preview switches, reading pixels, errors, timing. |
| [references/performance.md](references/performance.md) | It is heavy, or before you publish. |
| [references/shadertoy.md](references/shadertoy.md) | You port from Shadertoy, or hit a GLSL error. |
| [references/pinakothiki.md](references/pinakothiki.md) | You package, preview, validate or submit. |
