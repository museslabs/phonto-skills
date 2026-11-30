// The sun, for phonto wallpapers. From Pinakothiki's
// wallpapers/museslabs/common.glsl, which museslabs also wrote:
// https://github.com/museslabs/pinakothiki/blob/main/wallpapers/museslabs/common.glsl
// This copy is under the MIT license of phonto-skills, so a wallpaper under
// any license can use it. It differs from the original in one way: it takes
// the time of day as an argument, so a preview switch for the hour moves the
// sun too.
//
// Paste it into your common.glsl. Call sun(iDate.w), or pass the seconds
// that your hour switch gives (secondsNow() in assets/pack/common.glsl).
// Without a [location] in the user's config.toml, iLocation is the equator
// at the middle of the local time zone, so the sun rises near 06:00 and sets
// near 18:00.

// sun() needs PI. Delete this line if your common.glsl already defines it.
const float PI = 3.14159265;

// The sun at `seconds` since local midnight on the day of iDate, at
// iLocation. x is its elevation above the horizon, and y is its azimuth from
// north to the east, in degrees. z is the sunrise and w is the sunset, in
// seconds since local midnight. In a polar night, z and w are -1. In a polar
// day, z is 0 and w is 86400. Far north or south in summer, or far west of
// the middle of the time zone, the sunset can fall after midnight (Reykjavik
// in late June: just after 00:00). Then w < z, so take the day length as
// w > z ? w - z : w + 86400.0 - z. The formulas are NOAA's short ones: rise
// and set within about 2 minutes, elevation within half a degree.
vec4 sun(float seconds) {
    const int DAYS_BEFORE[12] = int[12](0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334);
    int year = int(iDate.x);
    int month = int(iDate.y);
    bool leap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;
    float day = float(DAYS_BEFORE[month] + int(iDate.z) - 1 + (leap && month > 1 ? 1 : 0));
    float lat = radians(iLocation.x);
    float lon = iLocation.y;
    float zone = iLocation.z * 60.0;   // minutes ahead of UTC

    // The fraction of the year, in radians.
    float g = 2.0 * PI / 365.0 * (day + (seconds / 3600.0 - 12.0) / 24.0);
    // How far the solar time is ahead of the clock, in minutes.
    float equation = 229.18 * (0.000075 + 0.001868 * cos(g) - 0.032077 * sin(g)
        - 0.014615 * cos(2.0 * g) - 0.040849 * sin(2.0 * g));
    // The latitude where the sun is overhead, in radians.
    float declination = 0.006918 - 0.399912 * cos(g) + 0.070257 * sin(g)
        - 0.006758 * cos(2.0 * g) + 0.000907 * sin(2.0 * g)
        - 0.002697 * cos(3.0 * g) + 0.00148 * sin(3.0 * g);

    float solar = seconds / 60.0 + equation + 4.0 * lon - zone;
    float hourAngle = radians(solar / 4.0 - 180.0);
    float cosZenith = clamp(sin(lat) * sin(declination)
        + cos(lat) * cos(declination) * cos(hourAngle), -1.0, 1.0);
    float elevation = 90.0 - degrees(acos(cosZenith));
    float azimuth = degrees(atan(sin(hourAngle),
        cos(hourAngle) * sin(lat) - tan(declination) * cos(lat))) + 180.0;

    // The sun is up when its center is 0.833 degrees below the horizon,
    // because the air bends its light and the disk has a size.
    float cosRise = cos(radians(90.833)) / (cos(lat) * cos(declination))
        - tan(lat) * tan(declination);
    vec2 times = vec2(-1.0);
    if (cosRise <= -1.0) {
        times = vec2(0.0, 86400.0);
    } else if (cosRise < 1.0) {
        float halfDay = degrees(acos(cosRise)) * 4.0;
        float noon = 720.0 - 4.0 * lon - equation + zone;
        times = mod(vec2(noon - halfDay, noon + halfDay) * 60.0, 86400.0);
    }
    return vec4(elevation, azimuth, times);
}
