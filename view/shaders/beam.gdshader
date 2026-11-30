shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
void fragment() {
	float n = fbm(vec2(UV.x * 3.0, UV.y * 6.0 - TIME * 3.5));
	float m = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	float e = 1.0 - m;
	float ar = 1.0 - smoothstep(0.0, 0.16, abs(fract(UV.y * 5.0 - TIME * 2.4 - abs(UV.x - 0.5) * 0.8) - 0.5));
	vec3 c = mix(vec3(1.0, 0.20, 0.03), vec3(1.0, 0.7, 0.2), n);
	ALBEDO = c * armed * (0.10 + 0.22 * n + 0.35 * e + ar * 0.18) * (0.75 + 0.25 * sin(TIME * 12.0));
}
