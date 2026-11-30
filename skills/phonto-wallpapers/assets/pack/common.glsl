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

// Seconds since local midnight.
float secondsNow() {
    float hour = float(HOUR);
    return hour >= 0.0 ? mod(hour, 24.0) * 3600.0 : iDate.w;
}

float darkMode() {
    float dark = float(DARK);
    return dark >= 0.0 ? dark : iColorScheme;
}

float workspaceNow() {
    return float(DEMO_STEP) > 0.0 ? (iTime < 2.0 ? 1.0 : 3.0) : iInput.workspace;
}

// The sun's elevation above the horizon in degrees, at `seconds` since local
// midnight. The elevation of assets/sun.glsl, without its leap-year day
// (0.4 degrees at most). Paste sun.glsl instead for the azimuth, sunrise or
// sunset.
float sunElevation(float seconds) {
    const int DAYS_BEFORE[12] = int[12](0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334);
    float day = float(DAYS_BEFORE[int(iDate.y)]) + iDate.z - 1.0;
    float g = 6.2831853 / 365.0 * (day + (seconds / 3600.0 - 12.0) / 24.0);
    float equation = 229.18 * (0.000075 + 0.001868 * cos(g) - 0.032077 * sin(g)
        - 0.014615 * cos(2.0 * g) - 0.040849 * sin(2.0 * g));
    float declination = 0.006918 - 0.399912 * cos(g) + 0.070257 * sin(g)
        - 0.006758 * cos(2.0 * g) + 0.000907 * sin(2.0 * g)
        - 0.002697 * cos(3.0 * g) + 0.00148 * sin(3.0 * g);
    float hourAngle = radians((seconds / 60.0 + equation + 4.0 * iLocation.y
        - 60.0 * iLocation.z) / 4.0 - 180.0);
    float lat = radians(iLocation.x);
    return degrees(asin(clamp(sin(lat) * sin(declination)
        + cos(lat) * cos(declination) * cos(hourAngle), -1.0, 1.0)));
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
