shader_type sky;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// evening over the garden: the sun just gone behind the trees, a moon already up
void sky() {
	vec2 p = EYEDIR.xy / (abs(EYEDIR.z) + 0.2);
	float u = clamp(p.y * 0.62 + 0.30, 0.0, 1.0);
	vec3 low = mix(vec3(0.86, 0.27, 0.055), vec3(0.95, 0.13, 0.03), heat / 3.0);
	vec3 col = mix(low, vec3(0.36, 0.070, 0.115), smoothstep(0.05, 0.42, u));
	col = mix(col, vec3(0.035, 0.026, 0.13), smoothstep(0.34, 0.95, u));
	vec2 s0 = p - vec2(-0.55, 0.02);
	col += vec3(1.0, 0.42, 0.10) * exp(-dot(s0, s0) * 3.0) * 0.55;
	float cl = fbm(vec2(p.x * 1.6 + clock * 0.006, p.y * 6.0)) - 0.42;                 // bars of cloud, lit from under
	col = mix(col, vec3(0.85, 0.24, 0.12), smoothstep(0.02, 0.22, cl) * 0.45 * smoothstep(-0.1, 0.35, p.y));
	vec2 m = p - vec2(0.95, 0.72);
	float r = length(m);
	col = mix(col, vec3(1.0, 0.95, 0.84), smoothstep(0.175, 0.167, r) * 0.9);
	col += vec3(0.5, 0.4, 0.36) * exp(-r * 4.6) * 0.14;
	COLOR = col;
	COLOR = shown(COLOR);
}
