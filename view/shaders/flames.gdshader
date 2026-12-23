shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// a front of fire along the foot of its quad
uniform float power = 0.0;
uniform float wide = 6.0;             // how many tongues wide it is
uniform float seed_ = 0.0;
void fragment() {
	vec2 p = vec2(UV.x * wide + seed_, 1.0 - UV.y);
	float T = clock * 1.3 + heat_t * 0.15;
	float n = inoise(vec2(p.x * 1.3, p.y * 1.6 - T * 1.7)) * 0.62 + inoise(vec2(p.x * 3.4 + 5.0, p.y * 3.9 - T * 3.1)) * 0.38;
	float h = (0.35 + 0.65 * vnoise(vec2(p.x * 0.9 - T * 0.3, T * 0.5))) * power * smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.90, UV.x);
	float d = h - p.y + (n - 0.5) * 0.75 * smoothstep(0.0, 0.25, p.y);
	float st = inoise(vec2(p.x * 5.2 - 3.0, p.y * 2.6 - T * 3.6));                // strands in it: it is seen through
	float a = smoothstep(0.0, 0.10, d) * (0.25 + 0.75 * smoothstep(0.30, 0.75, st + 0.35 * smoothstep(0.25, 0.0, d)));
	vec3 c = mix(vec3(0.85, 0.07, 0.005), vec3(1.0, 0.50, 0.09), smoothstep(0.55, 0.05, d) * st * 1.5) * a * 0.85;
	c += vec3(1.0, 0.16, 0.02) * power * exp(-p.y * 3.4) * 0.12 * smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x);
	ALBEDO = shown(c * min(power * 1.4, 1.0) * smoothstep(1.0, 0.75, p.y));
}
