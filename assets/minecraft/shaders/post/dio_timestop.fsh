#version 330

// Dio's time stop. Runs at the start of the glow-outline pass: wherever a glowing object in one of the
// two "time" colours covers the screen (the time-stop sphere), the world behind it is recoloured.
//   (254,1,254) = inverted colours - the bubble bursting out / collapsing back in
//   (1,254,254) = stopped time - drained, cold grey-green
// Everything else passes through untouched.

uniform sampler2D InSampler;    // the world
uniform sampler2D MaskSampler;  // glow silhouettes, in their glow colours

layout(std140) uniform SamplerInfo {
    vec2 OutSize;
    vec2 InSize;
};

in vec2 texCoord;

out vec4 fragColor;

const vec3 INVERT_KEY = vec3(254.0, 1.0, 254.0);
const vec3 STOPPED_KEY = vec3(1.0, 254.0, 254.0);

int keyOf(vec4 m) {
    if (m.a < 0.5) return 0;
    vec3 c = m.rgb * 255.0;
    if (all(lessThan(abs(c - INVERT_KEY), vec3(1.5)))) return 1;
    if (all(lessThan(abs(c - STOPPED_KEY), vec3(1.5)))) return 2;
    return 0;
}

void main() {
    vec4 world = texture(InSampler, texCoord);
    int key = keyOf(texture(MaskSampler, texCoord));
    if (key == 0) {
        fragColor = vec4(world.rgb, 1.0);
        return;
    }

    // The bubble's edge: some pixel a few texels away isn't inside it.
    vec2 px = 1.0 / OutSize;
    float edge = 0.0;
    for (int i = 0; i < 8; i++) {
        float a = float(i) * 0.7853982;
        vec2 o = vec2(cos(a), sin(a)) * px * 5.0;
        if (keyOf(texture(MaskSampler, clamp(texCoord + o, vec2(0.0), vec2(1.0)))) != key) edge = 1.0;
    }

    vec3 c;
    if (key == 1) {
        c = 1.0 - world.rgb;
        c = mix(c, vec3(1.0, 0.93, 0.6), edge * 0.9);           // a hot golden rim on the bubble
    } else {
        float luma = dot(world.rgb, vec3(0.299, 0.587, 0.114));
        c = mix(vec3(luma), world.rgb, 0.12);                    // nearly all colour drained out
        c = c * vec3(0.86, 0.97, 0.88) + vec3(0.02, 0.04, 0.03); // a cold green-grey cast
        vec2 v = texCoord - 0.5;
        c *= 1.0 - dot(v, v) * 0.9;                              // darker toward the edges
        c = mix(c, vec3(0.85, 1.0, 0.9), edge * 0.5);
    }
    fragColor = vec4(c, 1.0);
}
