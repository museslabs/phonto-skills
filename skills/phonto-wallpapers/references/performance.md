# Keeping the cost low

A wallpaper runs all day, on every display, often on a laptop on battery. A video wallpaper costs almost nothing because the hardware decodes it. A shader costs the work it does for each pixel in each frame. Newest version online: https://museslabs.org/docs/phonto/packs/#the-cost

## The cost model

cost per second ≈ fps × (pixels of each pass × work per pixel of that pass), summed over passes, for each display.

A 2560×1440 display at 60 fps is 221 million pixel shader runs a second for the image pass alone. Halve the fps, halve the cost. Halve `render_scale`, and each pass it scales costs a quarter. Every lever below attacks one factor.

## The levers, in order of effect

1. **`fps`.** Default 60 (a single `.glsl` file is always 60). Slow, ambient motion looks the same at 30; very slow change (light over the day) at 10-20. Keep 60 only for pointer-following, games and fast motion. Changing `fps` does not change speed if you animate with `iTime` and `iTimeDelta`.
2. **`render_scale`.** At 0.5 phonto draws a quarter of the pixels and scales up. Soft, blurry or painterly scenes lose nothing at 0.5-0.75. Sharp lines, text and pixel art need 1. It scales the image pass and buffers without `size` or `height`. A buffer with `size` or `height` keeps that size, so lower its `height` yourself.
3. **Small buffers.** A simulation of a smooth field (water, smoke, glow, trails) does not need screen resolution: `height = 300` to `540`. State needs a few texels: `size = [16, 3]`. koi runs its water at `height = 300` and its caustics at `height = 540`.
4. **`once = true`.** Anything that does not change after start: a background, terrain, a noise texture, lettering, layout. It draws once per display (and again after a resize). koi draws its pond bed once; dashboard draws its lettering once.
5. **Less work per pixel.**
   - Bounded loops with early exit. No 100-step raymarch over a 4K screen at 60 fps; use fewer steps, a lower `render_scale`, or a 2D look.
   - Fewer noise octaves; fold layers of noise into a `once` buffer and sample it.
   - Cull: skip work where nothing can show. koi's `tiles` buffer (`height = 72`) stores, for each small tile, which koi can be in it, so the image pass tests only the koi in its tile instead of all 12.
   - Branch on cheap tests first (distance to a bounding box) before costly shading.
   - Read state with `texelFetch` from a `nearest` buffer; compute per-frame constants (eased values, positions) once in a 1×1 state buffer, not in every pixel.
6. **Cheaper formats.** `rgba8` for colour you only show, `rgba16f` for fields, `rgba32f` only where precision matters.
7. **Do nothing when nothing changes.** A pass still runs every frame. If the picture only changes with the hour, lower `fps` a lot rather than redrawing an identical image 60 times a second.

## What the user controls

Tell users about these in the description when your wallpaper is heavy:

- `--pause-on-battery` or `--pause-below <PERCENT>` pause it on battery.
- On macOS it pauses when windows cover it (`[pause_behind]` in config.toml).
- `--span` draws the rectangle around all displays, gaps and empty corners included. Displays of different sizes or offsets cost more spanned than as separate copies.

## Measuring

dump is the only timer you have. It draws every frame from 0 to `--at`, so one dump at `--at 0` times only startup. Time two and subtract:

```sh
scratch="$(mktemp -d)"
time XDG_CONFIG_HOME="$scratch" phonto dump ./my-pack --at 0  --size 2560x1440 -o "$scratch/a.png"
time XDG_CONFIG_HOME="$scratch" phonto dump ./my-pack --at 20 --size 2560x1440 -o "$scratch/b.png"
```

(b − a) / (20 × fps) is the seconds per frame, with fps = 60 when the pack sets 0. Run the pair twice and keep the second: the first dump after a build pays a cold start (koi: 0.62 s, then 0.14 s).

For scale: koi takes 2.4 ms a frame at 2560×1440 on an Apple M5, which is 72 ms of GPU time each second at its 30 fps (measured). A laptop's integrated GPU is several times slower. If yours costs more per second than koi, cut it down with the levers above and compare again.

## Checklist

- [ ] `fps` is as low as the motion allows.
- [ ] `render_scale` is below 1 unless lines or text must be sharp.
- [ ] Every buffer has the smallest `size` or `height` that looks right.
- [ ] Everything static is in a `once = true` buffer.
- [ ] Loops are bounded and exit early; no full-screen raymarch at full rate.
- [ ] Timed with the two dumps above, before and after the last big change.
