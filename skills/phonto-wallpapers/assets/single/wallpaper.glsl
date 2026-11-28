// Hills: layers of hills drift past slowly, in day colours, or in night
// colours when the desktop prefers dark mode.
//
// A single-file phonto wallpaper: one pass at the full size of the screen,
// at most 60 frames per second, no channels and no inputs. For any of those,
// or to submit it to Pinakothiki, make a pack (see assets/pack). Render
// frames without touching the desktop:
//
//   scripts/render.sh wallpaper.glsl --define DARK=1

// Preview switches, for scripts/render.sh --define. Ship them at their
// defaults. float() reads each one, so DARK=1 and DARK=1.0 both work.
// DARK: 0 light, 1 dark, -1 follows the desktop.
#define DARK -1

float darkMode() {
    float dark = float(DARK);
    return dark >= 0.0 ? dark : iColorScheme;
}

float hash(float n) {
    return fract(sin(n * 127.1) * 43758.5453);
}

// Smooth value noise, from 0 to 1.
float noise(float x) {
    float i = floor(x);
    float f = fract(x);
    return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}

// The height of the top of hill layer k at x, in screen heights.
float ridge(float x, float k) {
    return 0.12 * noise(x * 1.6 + k * 13.0)
         + 0.05 * noise(x * 4.3 + k * 7.0)
         + 0.015 * noise(x * 11.0 + k * 3.0);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    // Screen heights: y from 0 at the bottom to 1 at the top, x in the same
    // units, so the hills keep their shape on any screen.
    vec2 p = fragCoord / iResolution.y;
    float dark = darkMode();

    vec3 skyLow = mix(vec3(0.97, 0.86, 0.72), vec3(0.15, 0.12, 0.24), dark);
    vec3 skyTop = mix(vec3(0.58, 0.72, 0.88), vec3(0.03, 0.04, 0.10), dark);
    vec3 color = mix(skyLow, skyTop, smoothstep(0.3, 1.0, p.y));

    // The far layer first. Each nearer layer is lower, darker, and drifts
    // faster. The edge is about one pixel wide at any resolution.
    float edge = 1.0 / iResolution.y;
    for (int i = 0; i < 5; i++) {
        float k = float(i);
        float x = p.x + iTime * 0.006 * (k + 1.0);
        float top = 0.70 - 0.115 * k + ridge(x, k);
        vec3 far = mix(vec3(0.70, 0.62, 0.68), vec3(0.22, 0.22, 0.34), dark);
        vec3 near = mix(vec3(0.18, 0.30, 0.30), vec3(0.03, 0.04, 0.08), dark);
        color = mix(color, mix(far, near, k / 4.0), smoothstep(top + edge, top - edge, p.y));
    }

    // A little noise against banding in the gradients.
    color += (fract(sin(dot(fragCoord, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 255.0;
    fragColor = vec4(color, 1.0);
}
