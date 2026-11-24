# Porting from Shadertoy, and GLSL ES 3.00 rules

phonto uses Shadertoy's conventions, so most shaders work after a copy and paste. Newest version online: https://museslabs.org/docs/phonto/making-wallpapers/#from-shadertoy

## Contents

- [Before you port: the license](#before-you-port-the-license)
- [What is the same](#what-is-the-same)
- [What is different](#what-is-different)
- [Steps](#steps)
- [GLSL ES 3.00 rules](#glsl-es-300-rules)

## Before you port: the license

A shader on Shadertoy is under CC BY-NC-SA 3.0 unless its author states another license in the code or the description. Read the top of the code and the description before anything else.

- If the shader states another license, that license applies. Pinakothiki accepts only the SPDX ids in [pinakothiki.md](pinakothiki.md#licenses); a license outside that list (or "all rights reserved") cannot go to the gallery.
- If it states none, the port is `CC-BY-NC-SA-3.0`. Pinakothiki accepts it. The port must stay under that license: you cannot relicense it as MIT or GPL.
- Pinakothiki asks you to ask the author before you port, and to link the original in `source`. Tell the user this; they ask, not you.
- Credit the author by name in `description` ("A port of X by Y"). `author` in wallpaper.toml is the GitHub username of whoever submits the port.
- Shadertoy's built-in textures and sounds (noise images, "Organic", "London", music) are not covered by the shader's license. Replace them with your own procedural noise (drawn once into a `once = true` buffer if it is costly) or with images you are allowed to ship.
- A shader that copies code from another shader carries that shader's license too. Check its credits.

For a personal wallpaper that never leaves the user's computer, the license matters less, but still keep the credit and the link in a comment.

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
| 4 channels | 8 channels (`iChannel4-7` are phonto only) |
| Channel types: cube maps, 3D textures, webcam, microphone, music | `sampler2D` only: buffers, images, video files, the keyboard |
| Music or microphone channel (FFT in a 512×2 texture) | `audio = true` and `iSpectrum[32]`, `iAudio`, `iChroma[12]`: rewrite the `texture(iChannelN, vec2(x, 0.25))` reads |
| Cubemap A, Sound tab (`mainSound`) | Not supported |
| `iChannelTime`, `iSampleRate` | Declared only so code compiles; `iSampleRate` is 44100 |
| `iTime` grows forever | Wraps to 0 after 24 hours, stops during pauses |
| `iFrame` counts from page load | Counts per display, restarts after a resize |
| Buffer format chosen by Shadertoy | `rgba16f` by default: set `format = "rgba32f"` for positions, times, counters, or when a ported simulation drifts or loses precision |
| Buffers at canvas size | Same by default; consider `height = ...` or `size = [...]` to save work |
| Canvas of ~800×450 in a browser | A full desktop, often 2560×1440 or more, all day, sometimes on battery |
| No pointer unless clicked | `iPointer` for hover, and clicks on the desktop |

## Steps

1. Read the license (above). Stop and tell the user if it does not allow the gallery and they want to publish.
2. Make a pack folder. Common tab → `common.glsl`. Each Buffer → a `[[buffer]]` with its shader and its channels in the same slots. Image → `[image]`.
3. Map each channel: a buffer by name, an image file you are allowed to ship, `{ keyboard = true }`, or a procedural replacement.
4. Delete any `uniform` declarations and `#version` lines copied from elsewhere.
5. Render with `scripts/render.sh` at several moments. Fix compile errors.
6. Make it a wallpaper: calmer speed, colours that sit behind icons and windows, `fps` 30 if motion is slow, `render_scale` or smaller buffers if it is heavy (see [performance.md](performance.md)). Check full desktop sizes and ultrawide: Shadertoy shaders are often tuned for 16:9 at 800 pixels wide.
7. Replace `iMouse` drag-to-rotate cameras with something that works without a pointer: slow automatic motion, `iPointer` hover, or nothing.
8. Optional: make it react to something phonto offers (time of day, dark mode, battery) only where it fits the shader.

## GLSL ES 3.00 rules

Errors that phonto, macOS and the browser all reject:

- No implicit int to float: `uv * 2` is an error, write `uv * 2.0`. `float(i)`, `int(x)` to convert. Integer division truncates.
- Every statement ends with `;`. Struct declarations end with `};`.
- Initialise every variable before you read it. An uninitialised `vec3 c;` is garbage on some GPUs and black on others.
- Array sizes are constant expressions. Arrays: `float a[3] = float[3](1.0, 2.0, 3.0);`. Indexing with a loop variable is fine.
- A global variable's initialiser must be a constant expression: `vec2 R = iResolution.xy;` at global scope is an error ("initializer of global variable `R' must be a constant expression"). Declare it inside a function, or use `#define R iResolution.xy`.
- Loops: bounded `for` loops with `break` are fine. Do not loop on a uniform without a constant upper bound.
- Reserved words of GLSL ES 3.00 cannot be names: `input`, `output`, `filter`, `sample`, `active`, `common`, `partition`, `interface`, `long`, `short`, `half`, `fixed`, `unsigned`, `namespace`, `using` and more ("illegal use of reserved word"). A variable named `texture` hides the `texture()` function.
- Do not declare `iTime`, `iResolution` or any phonto uniform. Do not use `gl_FragColor` or `texture2D` (that is GLSL ES 1.00).
- `mod()` of negatives, `atan(y, x)` with both 0, `pow(x, y)` with `x < 0`, `sqrt` and `log` of negatives, and `normalize(vec2(0.0))` give NaN or undefined results that differ between GPUs. Guard them.
- `precision highp` is already set for floats, ints and samplers.
