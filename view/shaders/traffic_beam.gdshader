shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
#include "common.gdshaderinc"
// Light trails over the streets at night, white one way and red the other: what a long exposure sees. UV.x along.
uniform float night = 0.0;
uniform float go = 0.0;
uniform vec3 col = vec3(1.0, 0.7, 0.35);
void fragment() {
	float l = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i), y = abs(UV.y - 0.25 - 0.25 * fi);
		float s = vnoise(vec2(UV.x * (26.0 + 9.0 * fi) - go * (0.55 + 0.2 * fi), fi * 7.0 + 3.0));
		l += smoothstep(0.10, 0.0, y) * smoothstep(0.42, 0.80, s);
	}
	ALBEDO = col * l * night * (0.65 + 0.35 * beat);
}
