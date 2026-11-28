# Porting from Shadertoy, and GLSL ES 3.00 rules

phonto uses Shadertoy's conventions, so most shaders work after a copy and paste. Newest version online: https://museslabs.org/docs/phonto/making-wallpapers/#from-shadertoy

## Contents

- [Get the code](#get-the-code)
- [Before you port: the license](#before-you-port-the-license)
- [What is the same](#what-is-the-same)
- [What is different](#what-is-different)
- [Steps](#steps)
- [GLSL ES 3.00 rules](#glsl-es-300-rules)

## Get the code

Shadertoy answers 403 to curl and WebFetch, so do not fetch the page. Ask the user to paste:

- the code of every tab: Common, Buffer A-D, Image;
- what each `iChannel` of each tab reads, with its filter and wrap settings (they are in the page, not in the code);
- the author's username, the description, and any license line.

## Before you port: the license

A shader on Shadertoy is under CC BY-NC-SA 3.0 unless its author states another license in the code or the description. Read the top of the code and the description before anything else.

- If the shader states another license, that license applies. Pinakothiki accepts only the SPDX ids in [pinakothiki.md](pinakothiki.md#licenses); a license outside that list (or "all rights reserved") cannot go to the gallery.
- If it states none, the port is `CC-BY-NC-SA-3.0`, or `CC-BY-NC-SA-4.0`, which the 3.0 license allows for adaptations. Pinakothiki accepts both. It cannot become MIT, GPL or any license without NC and SA.
- Pinakothiki asks you to ask the author before you port, and to link the original in `source`. Tell the user this; they ask, not you.
- Credit the author by name in `description` ("A port of X by Y"). `author` in wallpaper.toml is the GitHub username of whoever submits the port.
- Shadertoy's built-in textures and sounds (noise images, "Organic", "London", music) are not covered by the shader's license. Replace them with your own procedural noise (drawn once into a `once = true` buffer if it is costly) or with images you are allowed to ship.
- A shader that copies code from another shader carries that shader's license too. Check its credits.

A personal wallpaper that never leaves the user's computer skips the gallery rules. Still put the credit and the link in a comment at the top.

## What is the same

- `void mainImage(out vec4 fragColor, in vec2 fragCoord)`, GLSL ES 3.00 (WebGL 2), `texture()`, `texelFetch()`.
- `iResolution`, `iTime`, `iTimeDelta`, `iFrameRate`, `iFrame`, `iMouse` (same sign rules), `iDate`, `iChannel0-3`, `iChannelResolution`.
- The Common tab is `common = "common.glsl"`.
- Buffer A-D are `[[buffer]]` entries, in the same order. A buffer's channels are its `channels`. Reading a buffer that drew earlier in the frame gives this frame; reading itself or a later one gives the last frame.
- Buffer channels default to linear filter and clamp wrap; image channels to mipmap and repeat. Images load upright (`uv = (0, 0)` at the bottom left, as with Shadertoy's default vflip).
- The keyboard texture: 256 × 3, same rows, same key codes. `{ keyboard = true }`.
- The image pass output is opaque.

## What is different

| Shadertoy | phonto |
| --- | --- |
| `HW_PERFORMANCE`, `iCh0`-`iCh3`, `st_assert()` | Not defined. `#if HW_PERFORMANCE==0` fails with "undefined macro in expression". Put `#define HW_PERFORMANCE 0` at the top of `common.glsl` (or of the single file): the cheap branch suits a wallpaper. Rewrite `iChN.size` as `iChannelResolution[N]`, `iChN.sampler` as `iChannelN`, `iChN.time` as `iTime`. Delete `st_assert` calls. |
| 2D buffers are `rgba32f` | `rgba16f` by default, about 3 significant digits. Set `format = "rgba32f"` and `filter = "nearest"` on every buffer read as state (positions, velocities, times, counters, accumulation), or the simulation drifts or explodes. A buffer that only holds colour (trails, glow) can stay `rgba16f`. |
| `mipmap` filter on a buffer channel | An error: use `linear`. |
| 4 channels | 8 channels (`iChannel4-7` are phonto only) |
| Channel types: cube maps, 3D textures, webcam, microphone, music | `sampler2D` only: buffers, images, video files, the keyboard |
| Music or microphone channel (FFT in a 512×2 texture) | `audio = true` and `iSpectrum[32]`, `iAudio`, `iChroma[12]`: rewrite the `texture(iChannelN, vec2(x, 0.25))` reads |
| Cubemap A, Sound tab (`mainSound`) | Not supported |
| `iChannelTime`, `iSampleRate` | Declared only so code compiles; `iSampleRate` is 44100 |
| `iTime` grows forever | Wraps to 0 after 24 hours, stops during pauses |
| `iFrame` counts from page load | Counts per display, restarts after a resize, so an `iFrame == 0` reset runs again |
| Canvas of ~800×450 in a browser | A full desktop, often 2560×1440 or more, all day, sometimes on battery |
| No pointer unless clicked | `iPointer` for hover, and clicks on the desktop |

## Steps

1. Get the code and read the license (above). Stop and tell the user if the license does not allow the gallery and they want to publish.
2. Make a pack folder. Common tab → `common.glsl`. Each Buffer → a `[[buffer]]` with its shader and its channels in the same slots. Image → `[image]`.
3. Map each channel: a buffer by name, an image file you are allowed to ship, `{ keyboard = true }`, or a procedural replacement.
4. Delete copied `uniform` declarations and `precision` lines. A redeclared uniform renders on macOS and fails on Linux. A `precision mediump float;` compiles and lowers the rest of the file from phonto's highp. A `#version` line can stay: phonto blanks it.
5. Render with `scripts/render.sh` at several moments. Fix compile errors with the rules below.
6. Tie every per-frame step to time. A fade such as `col *= 0.97` runs at half speed at `fps = 30`. Write `col *= pow(0.97, 60.0 * min(iTimeDelta, 0.1));`. Do the same for decay, diffusion and advection steps.
7. Make it a wallpaper: calmer speed, colours that sit behind icons and windows, `fps` 30 if motion is slow, `render_scale` if it is heavy (see [performance.md](performance.md)). Check full desktop sizes and ultrawide: Shadertoy shaders are often tuned for 16:9 at 800 pixels wide.
8. Look at the 30 s frame for glow or bloom that builds up over the whole screen. Behind icons it reads as haze, so lower it until the background stays dark between the bright parts.
9. Give smooth feedback and field buffers (trails, glow, smoke, water) `height = 540` or less. At full desktop size they cost the most, and a smooth field looks the same smaller. Another pass then reads them with `texture(iChannelN, fragCoord / iResolution.xy)`, not `texelFetch(iChannelN, ivec2(fragCoord), 0)`, because `iResolution` is the size of the pass that reads. Inside the buffer, scale `iMouse.xy` by `iResolution.xy / iImageResolution.xy`.
10. Replace `iMouse` drag-to-rotate cameras with something that works without a pointer: slow automatic motion, `iPointer` hover, or nothing.
11. Optional: make it react to something phonto offers (time of day, dark mode, battery) only where it fits the shader.

## GLSL ES 3.00 rules

### Errors on every platform

- No implicit int to float: `uv * 2` is an error, write `uv * 2.0`. `float(i)`, `int(x)` to convert.
- Array sizes are constant expressions: `float a[3] = float[3](1.0, 2.0, 3.0);`. Indexing with a loop variable is fine.
- A global variable's initialiser must be a constant expression. `vec2 R = iResolution.xy;` at global scope fails ("non-constant global initializer" on macOS, "initializer of global variable `R' must be a constant expression" on Linux). Declare it inside a function, or use `#define R iResolution.xy`.
- Reserved words of GLSL ES 3.00 cannot be names: `input`, `output`, `filter`, `sample`, `active`, `common`, `partition`, `interface`, `long`, `short`, `half`, `fixed`, `unsigned`, `namespace`, `using` and more ("Reserved word"). This holds for `[inputs]` names too: the manifest accepts them, then the compile fails at a line in phonto's header.
- A global named after a built-in (`vec3 texture;`) is a redefinition error. So is a function with a built-in's name (`float smoothstep(...)`): rename it. A local `texture` compiles but hides `texture()` for the rest of its block.
- `gl_FragColor` and `texture2D` are GLSL ES 1.00: write to `fragColor` and call `texture()`.

### Errors on Linux and in the browser, but not on macOS

phonto on macOS compiles each pass as GLSL ES 3.10, which accepts these. Never use them, or the wallpaper renders on a Mac and fails everywhere else:

- Arrays of arrays (`float a[2][3]`): flatten to `float a[6]` and index `a[i * 3 + j]`.
- `textureGather()`: use four `texelFetch()`.
- `mix()` on ints or bools (`mix(1, 2, true)`): use `b ? y : x`.
- A redeclared uniform (`uniform float iTime;`).

### Compiles, but the picture is wrong or differs between GPUs

- Initialise every variable before you read it. An uninitialised `vec3 c;` is garbage on some GPUs and black on others. `fragColor` is `out`, so it starts undefined too: write all four components on every path, `.a` included in a buffer, where alpha is state.
- Integer `/` and `%` with a negative operand are undefined. Use `int(floor(float(a) / float(b)))` and `mod()`. `mod()` is defined for negatives: `mod(-1.0, 3.0)` is `2.0`, where C's `fmod` gives `-1.0`.
- `atan(y, x)` with both 0, `pow(x, y)` with `x < 0` or with `x == 0` and `y <= 0`, `sqrt` of a negative, `log` of `x <= 0`, division by 0, `normalize` of a zero vector and an array index out of range give undefined results. Guard the input: `pow(max(x, 1e-6), y)`, `log(max(x, 1e-6))`, `sqrt(max(x, 0.0))`. Never guard the result with `isnan()`: on Macs before macOS 15 and on Intel and AMD GPUs, fast math lets the compiler assume no NaN, so `isnan()` can come out false.
- A loop may run to a uniform. Still give it a constant cap, `for (int i = 0; i < 64; i++) { if (i >= n) break; ... }`, because a count you do not control can stall the GPU, and the desktop with it.
