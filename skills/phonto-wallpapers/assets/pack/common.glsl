// Valleys: the code that every pass shares.
//
// iChannel0 is the state buffer, one texel (see state.glsl):
//   x = the workspace that the view shows, eased, where 1 is the first.
//
// Positions are in screen heights: y from 0 at the bottom to 1 at the top,
// and x in the same units. Each workspace is one screen width further right.

// Preview switches, for scripts/render.sh --define. Ship them at their
// defaults. float() reads each one, so HOUR=21 and HOUR=21.0 both work.
// HOUR: 0 to 24 shows that hour; -1 follows the clock.
#define HOUR -1.0
// DARK: 0 light, 1 dark, -1 follows the desktop.
#define DARK -1
// DEMO_STEP: 1 switches from workspace 1 to 3 at 2 s, so that a render at
// --at "1.9 2.2 2.6 4" shows the view easing.
#define DEMO_STEP 0

float hourNow() {
    float hour = float(HOUR);
    return hour >= 0.0 ? hour : iDate.w / 3600.0;
}

float darkMode() {
    float dark = float(DARK);
    return dark >= 0.0 ? dark : iColorScheme;
}

float workspaceNow() {
    return float(DEMO_STEP) > 0.0 ? (iTime < 2.0 ? 1.0 : 3.0) : iInput.workspace;
}

vec4 state() {
    return texelFetch(iChannel0, ivec2(0, 0), 0);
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
