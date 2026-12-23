shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// a torch's flame, on a quad
uniform float power = 1.0;
uniform float seed_ = 0.0;
uniform float lean = 0.0;
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
	float T = clock * 1.9 + heat_t * 0.2 + seed_;
	p.x -= (lean + 0.25 * sin(clock * 2.1 + seed_)) * p.y * p.y;
	float n = inoise(vec2(p.x * 3.0 + seed_, p.y * 3.0 - T * 2.2)) * 0.6 + inoise(vec2(p.x * 7.0 - seed_, p.y * 6.0 - T * 4.0)) * 0.4;
	float w = 0.42 * pow(max(sin(3.1416 * pow(clamp(p.y / 0.92, 0.0, 1.0), 0.55)), 0.0), 0.8) * (0.7 + 0.3 * power);
	float d = abs(p.x) + (n - 0.45) * 0.55 * smoothstep(0.05, 0.6, p.y);
	float a = smoothstep(w, w * 0.45, d) * smoothstep(0.0, 0.05, p.y);
	vec3 c = mix(vec3(1.0, 0.16, 0.01), vec3(1.0, 0.72, 0.22), smoothstep(w * 0.7, 0.0, d) * (1.1 - 0.7 * p.y));
	c = c * a * 1.25 + vec3(1.0, 0.30, 0.05) * exp(-dot((p - vec2(0.0, 0.32)) * vec2(1.4, 1.6), (p - vec2(0.0, 0.32)) * vec2(1.4, 1.6)) * 5.0) * 0.28 * smoothstep(1.0, 0.7, abs(p.x)) * smoothstep(1.0, 0.8, p.y);
	ALBEDO = shown(c * power);
}
