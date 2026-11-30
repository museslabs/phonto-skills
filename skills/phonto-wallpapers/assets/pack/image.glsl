// The valleys. Each workspace has its own hues, and the view shows the one
// that the state buffer gives.

// The far and the near hill colour by day, at `place` workspaces from the
// first.
vec3 farHue(float place) {
    return 0.62 + 0.18 * cos(6.2832 * (0.13 * place + vec3(0.0, 0.33, 0.67)));
}

vec3 nearHue(float place) {
    return 0.22 + 0.12 * cos(6.2832 * (0.13 * place + vec3(0.1, 0.43, 0.77)));
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 p = fragCoord / iResolution.y;
    float aspect = iResolution.x / iResolution.y;
    float view = state().x - 1.0;

    // The day: 0 when the sun is 6 degrees below the horizon (the end of
    // dusk), 1 from 10 degrees above. It follows the season and the place.
    float day = smoothstep(-6.0, 10.0, sunElevation(secondsNow()));
    float night = max(1.0 - day, darkMode());

    vec3 skyLow = mix(vec3(0.97, 0.85, 0.70), vec3(0.14, 0.11, 0.22), night);
    vec3 skyTop = mix(vec3(0.56, 0.71, 0.88), vec3(0.02, 0.03, 0.09), night);
    vec3 color = mix(skyLow, skyTop, smoothstep(0.3, 1.0, p.y));

    float edge = 1.0 / iResolution.y;
    for (int i = 0; i < 5; i++) {
        float k = float(i);
        // Near layers move further for the same switch: parallax.
        float depth = 0.55 + 0.45 * k / 4.0;
        float x = p.x + view * aspect * depth;
        // Where this point of the layer is, in workspaces from the first.
        // The hues change along the way, so each valley has its own.
        float place = x / (aspect * depth);
        vec3 hill = mix(farHue(place), nearHue(place), k / 4.0);
        hill = mix(hill, hill * vec3(0.25, 0.27, 0.42), night);

        float top = 0.70 - 0.115 * k
            + 0.12 * noise(x * 1.6 + k * 13.0)
            + 0.05 * noise(x * 4.3 + k * 7.0);
        color = mix(color, hill, smoothstep(top + edge, top - edge, p.y));
    }

    color += (fract(sin(dot(fragCoord, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 255.0;
    fragColor = vec4(color, 1.0);
}
