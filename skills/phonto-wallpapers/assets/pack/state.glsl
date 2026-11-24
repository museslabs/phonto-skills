// The state: the workspace that the view shows. It eases toward the
// workspace that the input gives, so a switch pans the view instead of
// jumping. A command can print anything, so the input is clamped first.
void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    float target = clamp(iInput.workspace, 1.0, 99.0);
    vec4 s = state();
    // Buffers start as zeros, and iFrame starts again after a resize: start
    // at the workspace itself, not at 0.
    if (iFrame == 0) {
        s = vec4(target, 0.0, 0.0, 0.0);
    }
    // iTimeDelta keeps the speed the same at any fps. The clamp keeps a long
    // pause from turning into a jump.
    float dt = min(iTimeDelta, 0.1);
    s.x = mix(s.x, target, 1.0 - exp(-dt / 0.35));
    fragColor = s;
}
