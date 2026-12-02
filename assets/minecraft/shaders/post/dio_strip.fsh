#version 330

// Removes the time-stop sphere's glow colours from the outline buffer before the normal outline passes,
// so the sphere never draws a glow outline of its own. Other glowing things are left as they are.

uniform sampler2D InSampler;

in vec2 texCoord;

out vec4 fragColor;

const vec3 INVERT_KEY = vec3(254.0, 1.0, 254.0);
const vec3 STOPPED_KEY = vec3(1.0, 254.0, 254.0);

void main() {
    vec4 m = texture(InSampler, texCoord);
    vec3 c = m.rgb * 255.0;
    bool timeKey = m.a >= 0.5 && (all(lessThan(abs(c - INVERT_KEY), vec3(1.5)))
            || all(lessThan(abs(c - STOPPED_KEY), vec3(1.5))));
    fragColor = timeKey ? vec4(0.0) : m;
}
