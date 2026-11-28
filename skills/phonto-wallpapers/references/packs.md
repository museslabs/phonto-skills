# Packs: manifest.toml, buffers and channels

The exact format, from phonto's `src/procedural/pack.rs`. Newest version online: https://museslabs.org/docs/phonto/packs/ and https://museslabs.org/docs/phonto/images-and-videos/

## Contents

- [One file or a pack](#one-file-or-a-pack)
- [manifest.toml](#manifesttoml)
- [Buffers](#buffers)
- [State in a buffer](#state-in-a-buffer)
- [Channels](#channels)
- [Images](#images)
- [Live images](#live-images)
- [Videos](#videos)
- [Limits and errors](#limits-and-errors)

## One file or a pack

A single `.glsl` file with `mainImage` is a complete wallpaper: one pass, full screen size, 60 fps cap, no channels, no inputs, no sound. Choose a pack (a folder with `manifest.toml`) as soon as you need any of:

- state that lasts from frame to frame (a simulation, clicks, eased inputs, a game),
- more than one pass, or a part that never changes (`once`),
- a lower `fps` or `render_scale` (a single file always draws at 60 fps and full size),
- images, a video, the keyboard,
- sound (`audio = true`), inputs (`[inputs]`), actions (`[actions]`),
- shared code in `common.glsl`.

Even a stateless wallpaper often wants a pack, only to set `fps = 30`.

## manifest.toml

Unknown keys are errors, at every level. Only these keys are required: `[image]` and its `shader`, `name` and `shader` in each `[[buffer]]`, and `buffer` and `names` in `[actions]`.

```toml
name = "Rain on glass"       # default: the folder name
fps = 30                     # frame cap; 0 = uncapped; default 60
render_scale = 0.5           # 0 < x <= 1, default 1. Scales the image pass and buffers without size or height
common = "common.glsl"       # code before the code of every pass (Shadertoy's Common tab)
audio = false                # true: phonto listens to what the computer plays

[[buffer]]                   # 0 to 8, drawn in this order each frame
name = "drops"               # unique, used by channels and [actions]
shader = "drops.glsl"
channels = [{ buffer = "drops", filter = "nearest" }]
size = [64, 4]               # OR height = 300; not both. 1 to 8192 each
format = "rgba32f"           # rgba16f (default), rgba32f, rgba8
once = false                 # true: draw only on the first frame of a render target

[[buffer]]                   # which action is under each pixel
name = "pick"
shader = "pick.glsl"
format = "rgba8"             # required for the [actions] buffer

[image]                      # the pass on screen
shader = "image.glsl"
channels = ["drops", "glass.png"]

[inputs]                     # values from user commands; see commands-and-actions.md
busy = 0.0

[actions]                    # click targets; see commands-and-actions.md
buffer = "pick"
names = ["browser"]
```

Paths are relative to the folder. Write a comment block at the top of the manifest: what the wallpaper is, how to use it, how to run it (`phonto pinakothiki:<id>`). Comment each buffer with what it holds. Every gallery manifest does this.

## Buffers

A buffer is an offscreen pass with two textures (ping-pong), so it can read its own last frame.

| key | meaning |
| --- | --- |
| (no `size`, no `height`) | The size of the image pass, as on Shadertoy. |
| `size = [w, h]` | Fixed size in pixels. For state: one texel per creature, per fighter, per string. |
| `height = h` | Fixed height; the width follows the screen's aspect ratio. A simulation then looks and runs the same at every resolution. Smooth fields (water, smoke, glow) can be low: 300-540. |

`render_scale` shrinks the image pass and buffers with neither key. A buffer with `size` or `height` keeps exactly that size.
| `format = "rgba16f"` | Default. Half floats: values outside 0-1, about 3 significant digits. Enough for colour and smooth fields. |
| `format = "rgba32f"` | Full floats. Use for positions, velocities, times, counters, bit masks. Use `filter = "nearest"` on it: some GPUs cannot filter 32-bit floats, and phonto then forces nearest with a warning. |
| `format = "rgba8"` | 0-1 in 1/255 steps. Least memory. Required for the actions buffer. |
| `once = true` | Draws only when the render target is new (start, or the display changed size), then keeps the result. For a background, a noise texture, lettering, anything that never changes. |

If the GPU cannot draw to the format, phonto uses a smaller one and logs a warning (16-bit, else 8-bit clamped to 0-1).

Read order: a pass that reads a buffer drawn earlier in this frame gets this frame. A pass that reads itself, or a buffer drawn later, gets the last frame. Same as Shadertoy. Order the `[[buffer]]` entries so data flows forward.

Each display has its own buffers at its own size, so state differs per display. With `--span`, all displays share one set.

## State in a buffer

The standard pattern (agon/game.glsl, dashboard/state.glsl, workspaces/camera.glsl):

```glsl
// state.glsl: one texel. x = the eased value, y = the time of the last click.
void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec4 s = texelFetch(iChannel0, ivec2(0, 0), 0);   // channels = [{ buffer = "state", filter = "nearest" }]
    if (iFrame == 0) {
        s = vec4(iInput.level, -100.0, 0.0, 0.0);      // start at the value, not at 0
    }
    float dt = min(iTimeDelta, 0.1);                   // no jump after a pause
    s.x = mix(s.x, iInput.level, 1.0 - exp(-dt / 0.6)); // ease, time constant 0.6 s
    if (iMouse.w > 0.0) s.y = iTime;                    // a click happened this frame
    fragColor = s;
}
```

- Always initialise on `iFrame == 0`. Buffers start as zeros, and `iFrame` restarts after a resize.
- Use `iTimeDelta` for motion, so speed does not depend on fps. Clamp it.
- Lay out texels in a comment in `common.glsl`: which texel holds what, in which channel. Every gallery pack does this, and it is what keeps a state buffer readable.
- For many texels, branch on `ivec2(fragCoord)` and write each texel's own update.

## Channels

`channels[n]` is `iChannelN`, up to 8. A channel is a string or a table.

- A string is a buffer name if one exists, else an image path in the pack. So a misspelt buffer name fails as `load texture .../stat`, not as a missing buffer.
- A table has exactly one of `buffer = "name"`, `texture = "file.png"`, `video = "file.mp4"`, `keyboard = true`, plus optional `filter`, `wrap`, `watch`.

| key | values | default |
| --- | --- | --- |
| `filter` | `nearest`, `linear`, `mipmap` (images only) | `linear` for buffers and videos, `mipmap` for images, `nearest` for the keyboard |
| `wrap` | `clamp`, `repeat`, `mirror` | `clamp` for buffers, videos and keyboard; `repeat` for images |
| `watch` | `true` reloads the image when its file changes (images only) | `false` |

Use `filter = "nearest"` for every state buffer and read it with `texelFetch`. Use `linear` (the default) for buffers you sample as pictures. `mipmap` on a buffer or video is an error.

## Images

Any format of the Rust `image` crate: PNG, JPEG, WebP, GIF, BMP and others. Not SVG: Pinakothiki accepts `.svg` files, but phonto cannot load one as a texture. `uv = (0, 0)` is the bottom-left corner. `iChannelResolution[n].xy` is the size.

Good uses: a font atlas for text (zero-tv/font.png, dashboard/labels.png), a logo with alpha (museslabs/lyre.png), painted art. Keep them small: the gallery limit is 25 MB for all files, and every user downloads them. A script that makes an image (dashboard/labels.mjs, zero-tv/tools/) may ship in the folder, but phonto never runs it.

Prefer procedural noise over noise images. If noise is costly, draw it once into a `once = true` buffer. Never ship Shadertoy's own textures: their license is not yours to give.

## Live images

```toml
channels = [{ texture = "~/.cache/phonto/cover.jpg", watch = true }]
```

phonto checks the file once a second and reloads it. A script writes the new image to another file and renames it into place. The path can be absolute or start with `~/`. Until the file exists the channel is empty. `dump` runs the input commands first, then reloads watched images.

Pinakothiki does not accept paths outside the wallpaper's folder, so a live image only works in a personal wallpaper. For the gallery, use `[inputs]` numbers instead.

## Videos

```toml
channels = [{ video = "room.mp4" }]
```

The GPU decodes it, it loops, its sound never plays, and it runs at the speed of `iTime` (it stops when time stops). The channel is black until the first frame. `dump` decodes every frame up to `--at`, so a long `--at` is slow.

For the gallery and for macOS: use MP4 (H.264) or MOV. macOS cannot open WebM or Matroska, although Pinakothiki accepts `.webm`. For HEVC, add `-tag:v hvc1`: macOS does not decode HEVC tagged `hev1`. Keep the file small: re-encode at the size you need, for example `ffmpeg -i in.mov -an -vf scale=1280:-2 -c:v libx264 -crf 26 -preset slow -movflags +faststart out.mp4`. zero-tv shows a video under drawn graphics.

## Limits and errors

| limit | value |
| --- | --- |
| buffers | 8 |
| channels per pass | 8 |
| buffer `size` / `height` | 1 to 8192 |
| inputs | 16 |
| actions | 1 to 255 |
| input names | letters, digits, `_`; start with a letter; no `gl_` prefix; no `__`; not a GLSL keyword or reserved word (`input`, `output`, `filter`, `sample`, `active`, ...). The manifest accepts those, then the shader fails to compile at a line of phonto's header. |
| action names | letters, digits, `_`, `-` |

Errors phonto gives, and what they mean:

| message (as phonto prints it) | fix |
| --- | --- |
| unknown field `frmat`, expected one of `name`, `shader`, ... | A typo or a key at the wrong level. The message lists the valid keys. |
| data did not match any variant of untagged enum ChannelManifest | A typo or a wrong value inside a channel table `{ ... }`. The valid keys are `buffer`, `texture`, `video`, `keyboard`, `filter`, `wrap`, `watch`. |
| missing field `image` (or `name`, `shader`, ...) | A required key is missing. See the top of [manifest.toml](#manifesttoml). |
| no [[buffer]] is named `x` | A channel or `[actions]` names a buffer that does not exist. |
| set exactly one of `buffer`, `texture`, `video`, or `keyboard` | A channel table with none or two of them. |
| filter = "mipmap" is only supported for textures, not buffers or videos | Use `linear` or `nearest` on buffers and videos. |
| set at most one of `size` or `height` | Pick one. |
| the actions buffer `x` must set format = "rgba8" | Add `format = "rgba8"` to that buffer. |
| ... does not define `mainImage(out vec4, in vec2)` | Every pass needs `mainImage`, buffers too. |
| `x` is not a GLSL name. Use letters, digits, and _, and start with a letter | Rename the `[inputs]` key. |
| load texture ... | The image is missing or not a supported format (SVG is not), or a short channel string misspells a buffer name. |
| Linux: shader compile failed: 0:N(C): error: ... | Line N, column C of the pass file (`1:N` is the common file). |
| macOS: ERROR: 0:N: ... | Line N of the pass file (`1:N` is the common file). No column, and only the first error. |
