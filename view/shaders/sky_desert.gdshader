shader_type sky;
#include "shown.gdshaderinc"
global uniform float heat;
void sky() {
	vec2 p = EYEDIR.xy / (abs(EYEDIR.z) + 0.15);
	float k = heat / 3.0;
	float u = clamp(p.y * 0.8 + 0.2, 0.0, 1.0);
	vec3 col = mix(mix(vec3(0.95, 0.72, 0.46), vec3(0.98, 0.45, 0.20), k), mix(vec3(0.30, 0.55, 0.72), vec3(0.42, 0.16, 0.30), k), smoothstep(0.0, 0.9, u));
	vec2 s = p - vec2(-0.85, 0.78);
	float r = length(s);
	float rad = 0.15 + 0.03 * heat;
	col = mix(col, vec3(1.0, 0.93, 0.75), smoothstep(rad + 0.02, rad, r));
	col += vec3(1.0, 0.65, 0.3) * exp(-r * (3.0 - 0.5 * heat)) * (0.20 + 0.10 * heat);
	COLOR = col * 0.72;
	COLOR = shown(COLOR);
}
