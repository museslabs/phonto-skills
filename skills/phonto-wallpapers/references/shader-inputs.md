# Shader inputs

Everything a phonto shader can read. Newest version online: https://museslabs.org/docs/phonto/shader-inputs/

## Contents

- [What phonto adds to every pass](#what-phonto-adds-to-every-pass)
- [Uniforms](#uniforms)
- [What dump and the gallery preview give](#what-dump-and-the-gallery-preview-give)
- [Coordinates](#coordinates)
- [The pointer and clicks](#the-pointer-and-clicks)
- [The keyboard](#the-keyboard)
- [Sound](#sound)
- [Dark mode, the battery, the time](#dark-mode-the-battery-the-time)
- [The sun](#the-sun)
- [Across displays: --span and iDisplays](#across-displays---span-and-idisplays)
- [Inputs from commands: iInput](#inputs-from-commands-iinput)
- [Action labels](#action-labels)

## What phonto adds to every pass

phonto builds each pass from: its header, the common file, the pass file, and a `main()`:

```glsl
#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
uniform ...;                        // every uniform below
out vec4 phonto_FragColor;
// + the action label functions, if the pack has [actions]
// + struct phonto_Inputs { ... }; uniform phonto_Inputs iInput;  if the pack has [inputs]
#line 1 1   <common.glsl>
#line 1 0   <the pass file>
#line 1 2
void main() {
    phonto_FragColor = vec4(0.0, 0.0, 0.0, 1.0);
    mainImage(phonto_FragColor, gl_FragCoord.xy);
    phonto_FragColor.a = 1.0;       // image pass only; a buffer keeps its alpha
}
```

So:

- Do not write `#version`, precision lines or `uniform` declarations for these names. macOS accepts a redeclared uniform of the same type, but Linux rejects it, so a shader that renders on a Mac can fail on Linux. A `#version` line in your file becomes an empty line.
- `fragColor` starts as opaque black. In a buffer, alpha is a fourth value you can store. In the image pass, alpha is always 1.
- `iInput` exists only when the manifest has `[inputs]`. A single `.glsl` file has no `[inputs]`, so it cannot use `iInput`.
- `iActionLabel()` and its friends exist only when the manifest has `[actions]`. Do not name anything `iActionLabels`, `iActionCount` or `PHONTO_MAX_LABEL`.
- Compile errors use these source numbers: `0:12` is line 12 of the pass file, `1:12` is line 12 of the common file, `2:N` is phonto's `main()`. Linux (Mesa) adds the column: `0:12(5)`. macOS prints `ERROR: 0:12:` with no column, and only the first error, so fix it and compile again to find the next. An error on an `[inputs]` name (`'input' : Reserved word`) points into phonto's header, not your file: rename the key.

## Uniforms

| uniform | type | value |
| --- | --- | --- |
| `iResolution` | `vec3` | Size of this pass in pixels, `z` = 1. For a buffer with `size`, that size; with `height`, that height. Otherwise the screen size × `render_scale`. |
| `iImageResolution` | `vec3` | phonto only. Size of the image pass. `iMouse` and `iPointer` are in these pixels. |
| `iTime` | `float` | Seconds of playback. Stops during a pause (battery pause, hidden on macOS). Wraps to 0 after 24 hours. |
| `iTimeDelta` | `float` | Seconds since the last frame. At most 0.25, or two frame periods below 8 fps. |
| `iFrameRate` | `float` | Frames per second, smoothed. |
| `iFrame` | `int` | Frames drawn on this display since its render target was made. Starts again at 0 when the display changes size. Use `iFrame == 0` to initialise state. |
| `iDate` | `vec4` | Year, month 0-11, day 1-31, seconds since local midnight. Local time. |
| `iMouse` | `vec4` | As on Shadertoy. See [the pointer](#the-pointer-and-clicks). |
| `iPointer` | `vec4` | phonto only. `xy` pointer position, `z` 1 while over the visible desktop, `w` 1 while the left button is down. |
| `iAudio` | `vec4` | phonto only. Smoothed bass, mids, treble, volume, each 0-1. 0 unless the manifest has `audio = true`. |
| `iSpectrum[32]` | `float[32]` | phonto only. 32 smoothed bands, 40 Hz to 11 kHz, log scale, 0-1. 0 without `audio = true`. |
| `iChroma[12]` | `float[12]` | phonto only. Strength of each note name C, C#, ... B over 130 Hz-5 kHz, 0-1. The strongest is near 1 while sound plays. 0 without `audio = true`. |
| `iColorScheme` | `float` | phonto only. 1 if the desktop prefers dark colors, else 0. |
| `iBattery` | `vec4` | phonto only. `x` charge 0-1, `y` 1 while charging, `z` 1 on AC power, `w` 1 if there is a battery. Without a battery, `x` = 1. Read every 10 s. |
| `iLocation` | `vec4` | phonto only. `x` latitude, `y` longitude (degrees, north and east positive), `z` local UTC offset in hours, `w` 1 if the user set `[location]`. Without one: latitude 0, longitude = 15 × offset, `w` = 0 (sun rises near 06:00, sets near 18:00). |
| `iDisplays[8]` | `vec4[8]` | phonto only. Each display as `x, y, width, height` in image-pass pixels from the bottom left. Without `--span`: one display, the whole image. |
| `iDisplayCount` | `int` | phonto only. Number of valid entries in `iDisplays`. |
| `iInput` | struct | phonto only. `iInput.<name>` for each `[inputs]` key, a `float` to `vec4`. |
| `iChannel0`..`iChannel7` | `sampler2D` | The pass's channels. Shadertoy has 0-3. An unset channel is black. |
| `iChannelResolution[8]` | `vec3[8]` | Size of each channel in pixels. |
| `iChannelTime[8]` | `float[8]` | Same as `iTime`. Only so that Shadertoy code compiles. |
| `iSampleRate` | `float` | Always 44100. Only so that Shadertoy code compiles. |

All channels are `sampler2D`. There are no cube maps, no 3D textures, no `mainSound`.

## What dump and the gallery preview give

You test with `phonto dump`, and people first see your wallpaper in the gallery's browser preview. Both differ from a desktop. Design so that the default state looks right in both.

| input | `phonto dump` | Pinakothiki preview (browser) |
| --- | --- | --- |
| `iTime` | `--at`. dump draws every frame from 0 at the pack's `fps` (60 if uncapped), so buffers evolve as on screen. | Real time. With reduced motion, frame 0 shows until the viewer presses Play. |
| `iDate` | The real clock now. | The real clock. The `hour` control replaces the time of day. It shows when the code reads `iLocation` and `[preview] controls` is unset, or when `controls` lists `"hour"`. |
| `iLocation` | `[location]` of the config, else the equator default. | Always the equator default (`w` = 0). |
| `iColorScheme` | The real desktop setting now. | The page theme (light or dark). |
| `iBattery` | The real battery now. | `1, 0, 1, 0` (no battery) unless the `battery` control shows. |
| `iMouse`, `iPointer` | All 0: never clicked, pointer not over. | The real pointer on the canvas. |
| keyboard | No keys. | Keys after a click on the canvas. |
| sound | Silence. | Silence, or a tune if `audio = true` and the viewer plays one. |
| `iInput` | Defaults, or `[[input]]` commands of the config, run once. | Defaults, or the built-in controls (`load`, `temperature`, `memory`, `workspace`) and a slider for each other float input. |
| `iDisplays` | One display, the whole image. | One display (the gallery page). |
| size | `--size` (1920x1080 by default). | A small canvas, at most about 1.1 million pixels × `render_scale`². |

`scripts/render.sh` sets inputs and a location for a dump. For what neither can fake (the hour, dark mode, a click, sound, several displays), add `#define` switches. See [rendering.md](rendering.md#preview-switches).

## Coordinates

- `fragCoord` is in pixels of the pass, origin at the bottom left, pixel centres at `.5`.
- Use aspect-correct coordinates so the scene does not stretch: `vec2 p = (fragCoord - 0.5 * iResolution.xy) / iResolution.y;` gives `y` from -0.5 to 0.5 and `x` scaled by the aspect ratio.
- Size things relative to `iResolution.y`, not in pixels. The same wallpaper runs at 1280x800, 2560x1440, 5120x2880, ultrawide and portrait, and in a small browser canvas. A line that is `1.0 / iResolution.y` wide is one pixel at any size.
- `iMouse` and `iPointer` are always in image-pass pixels. In a buffer with its own size: `vec2 m = iPointer.xy * iResolution.xy / iImageResolution.xy;`.
- Images and videos load with `uv = (0, 0)` at their bottom-left corner, so `texture(iChannel0, fragCoord / iResolution.xy)` shows them upright.
- Read state texels exactly with `texelFetch(iChannel0, ivec2(i, 0), 0)`, not `texture()`.
- With `render_scale` below 1, `iResolution` of the image pass and of buffers without `size` or `height` is the smaller size, and phonto scales the image up.
- On macOS, the screen size is in points, so a Retina display that looks like 2560x1440 draws 2560x1440 pixels.

## The pointer and clicks

`iMouse` follows Shadertoy:

- `xy`: where the pointer was while the left button was held (the drag position).
- `zw`: where the last click was. `z` > 0 while the button is held, negative after release. `w` > 0 only on the first frame after a press, negative after.
- All 0 until the first click.
- A short click can end before the next frame, so use `abs(iMouse.zw)` for the click position and `iMouse.w > 0.0` for "a click happened this frame".

`iPointer` is phonto's hover input: `xy` position, `z` = 1 while over the wallpaper, `w` = 1 while the left button is down. Use it for hover effects and to know whether the pointer is there at all.

Where the pointer reaches the wallpaper:

- Wayland: only where no window covers the desktop.
- macOS: `iPointer.xy` follows the pointer everywhere, also under windows. `iPointer.z` is 1 only where the desktop is under the pointer, so gate hover effects on `z` or they follow the pointer behind every window. Only a click on the desktop reaches `iMouse`. Finder also gets the click (it deselects icons, and by default macOS moves windows away; the user can set System Settings > Desktop & Dock > Click wallpaper to reveal desktop to "Only in Stage Manager").

Keep state from clicks in a buffer (see [packs.md](packs.md#state-in-a-buffer)). To trigger something once per click, compare in the buffer: `if (iMouse.w > 0.0) { ...store abs(iMouse.zw) and iTime... }`.

The other left-button presses between two frames run actions but only the last one shows in `iMouse`.

## The keyboard

A channel `{ keyboard = true }` gives the Shadertoy keyboard texture: 256 wide (JavaScript key codes), 3 rows. Row 0 = 1 while down, row 1 = 1 on the frame after a press, row 2 flips on each press.

```glsl
bool space = texelFetch(iChannel1, ivec2(32, 0), 0).x > 0.5;
bool aPressed = texelFetch(iChannel1, ivec2(65, 1), 0).x > 0.5;
```

Codes follow the key's place on a US keyboard (the key right of Tab is always 81, Q). The wallpaper gets keys only after the user clicks it, and loses them when a window takes focus. Say "click it first" in the description and in `[preview] hint`. With nobody at the keys, the wallpaper must still look alive (agon plays itself).

## Sound

Set `audio = true` in the manifest. Then `iAudio`, `iSpectrum` and `iChroma` carry the sound the computer plays (never the microphone). phonto listens only for packs that ask. `dump` is always silent. To preview a sound wallpaper with dump, add a `#define DEMO 0` switch that replaces the sound with a pattern (museslabs/common.glsl does this). Silence must also look good: most of the time nothing plays.

## Dark mode, the battery, the time

- `iColorScheme`: follow it for colours when it fits the idea. A change shows at once. On Linux it comes from the XDG desktop portal (GNOME, KDE, GTK portal). Without a portal it is 0.
- `iBattery`: charge, charging, AC, has-battery. A desktop has no battery: `w` = 0 and `x` = 1. Always handle `w` = 0.
- `iDate.w / 3600.0` is the local hour. For light that follows the real day, use the sun (below), not fixed hours: away from the equator, fixed hours are an hour or more wrong in winter and in summer. The pack template does this with `sunElevation()`.

## The sun

`assets/sun.glsl` has `vec4 sun(float seconds)`. Pass `iDate.w`, or the seconds your hour switch gives, so that `--define HOUR=...` moves the sun too. It returns `x` elevation in degrees, `y` azimuth from north towards east in degrees, `z` sunrise and `w` sunset in seconds since local midnight (`-1, -1` in a polar night; `0, 86400` in a polar day). It reads the date from `iDate`, the place from `iLocation`, and needs a `PI` constant. Copy it into your `common.glsl`. For the elevation alone, copy `sunElevation()` from `assets/pack/common.glsl`.

Typical use: day when `s.x > 0.0`, twilight for `-6.0 < s.x < 0.0`, night below. Map the day between sunrise and sunset to a 0-1 "day progress" for colours (koi/common.glsl, `hourOfDay()`). Far north in summer the sunset can fall after midnight, so `w < z`: take the day length as `s.w > s.z ? s.w - s.z : s.w + 86400.0 - s.z`, and check `s.z < 0.0` (polar night) first.

Without `[location]`, the sun rises near 06:00 and sets near 18:00 every day. Tell users to set `[location]` in config.toml in your description if your wallpaper follows the sun.

## Across displays: --span and iDisplays

Without `--span`, each display runs its own copy at its own size, with its own buffers and state. With `phonto --span <wallpaper>`, phonto draws one image for the whole desktop:

- `iResolution`, `fragCoord`, `iMouse`, `iPointer` cover the bounding box of all displays (gaps included).
- `iDisplays[i]` is each display's rectangle inside that image; `iDisplayCount` how many.
- All displays share one set of buffers, so a simulation continues across them.

Most shaders span with no change. A subject in the middle of the image falls on the edge between two displays. Put the subject inside one display instead:

```glsl
// The display nearest the middle of the image (dashboard/common.glsl).
vec4 middleDisplay() {
    vec4 best = vec4(0.0, 0.0, iResolution.xy);
    float nearest = 1e9;
    for (int i = 0; i < 8; i++) {
        vec4 d = iDisplays[i];
        float distance = length(d.xy + 0.5 * d.zw - 0.5 * iResolution.xy);
        if (i < iDisplayCount && distance < nearest - 1.0) { best = d; nearest = distance; }
    }
    return best;
}
```

`iDisplays` is in image-pass pixels: in a buffer with its own size, scale it by `iResolution.xy / iImageResolution.xy`. The koi pond gives each display its own vignette with a `displayAt(fragCoord)` helper (koi/common.glsl). `dump` has no `--span`; to check a layout, route `iDisplays` through a helper and add a preview switch that returns two fixed rectangles.

## Inputs from commands: iInput

Declared in `[inputs]` (see [commands-and-actions.md](commands-and-actions.md)). Each input is a field of the struct `iInput`, so names never clash with your own. An input keeps its default until a command gives a value, and many users never turn the command on. So:

- Choose defaults that look good and mean "no reading yet" when that matters (dashboard uses 0 and plays a demo).
- Ease inputs over time in a state buffer instead of jumping when a new value comes (workspaces/camera.glsl, dashboard/state.glsl).
- Values can be anything a command prints: clamp and sanitise before use.

## Action labels

With `[actions]`, every pass also gets:

| function | result |
| --- | --- |
| `int iActionLabel(int action, int index)` | Unicode code point at `index` (from 0) of the label of `action` (1 = first name). 0 after the end. |
| `int iActionLabelLength(int action)` | Characters in the label, 0 if none. |
| `bool iActionHasCommand(int action)` | True if the user gave the action a command. |

Labels come from the user's `[[action]]` entries (`label = "Firefox"`). At most 32 characters (longer ones are cut). Characters above U+FFFF show as `?`. phonto reads them at start, so a `once = true` buffer can render them. phonto draws no text: draw the characters yourself, for example from a font atlas image (zero-tv/font.png and tapes.glsl). Show something sensible when a label is empty.
