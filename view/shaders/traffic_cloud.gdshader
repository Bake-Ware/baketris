shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// small clouds that go by under one, over the roofs
uniform float seed_ = 0.0;
uniform float night = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float n = ifbm(UV * vec2(3.6, 2.6) + seed_ + vec2(clock * 0.03, 0.0)), m = ifbm(UV * vec2(3.6, 2.6) + seed_ + vec2(clock * 0.03 + 0.10, 0.14));
	float a = smoothstep(0.40, 0.66, n + 0.42 * (1.0 - length(p * vec2(1.0, 1.15))) - 0.16) * smoothstep(1.0, 0.70, max(abs(p.x), abs(p.y)));
	vec3 c = mix(vec3(0.50, 0.58, 0.70), vec3(0.96, 0.95, 0.92), clamp(0.55 + (n - m) * 4.0, 0.0, 1.0));
	ALBEDO = shown(mix(c, vec3(0.10, 0.09, 0.20), night));
	ALPHA = a * 0.62;
}
