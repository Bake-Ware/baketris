shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
uniform vec3 col : source_color = vec3(1.0, 0.9, 0.55);
void fragment() {
	float n = fbm(vec2(UV.x * 4.0 + clock * 0.05, UV.y * 0.8 - clock * 0.03));
	float m = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x) * smoothstep(1.0, 0.3, UV.y) * n;
	ALBEDO = mix(col, vec3(1.0, 0.5, 0.15), heat / 3.0) * m * (0.14 + 0.07 * heat + 0.05 * beat * heat * 0.4);
}
