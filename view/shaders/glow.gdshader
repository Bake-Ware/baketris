shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
#include "common.gdshaderinc"
uniform vec3 col : source_color = vec3(1.0);
uniform float power = 1.0;
uniform float beat_k = 0.4;
uniform float heat_k = 0.3;
uniform int shape = 0;   // 0 flat, 1 a vertical beam, 2 a soft disc
void fragment() {
	float m = 1.0;
	if (shape == 1) m = pow(max(0.0, 1.0 - abs(UV.x - 0.5) * 2.0), 2.0) * smoothstep(0.0, 0.3, UV.y) * (1.0 - UV.y * 0.3);
	if (shape == 2) m = pow(max(0.0, 1.0 - length(UV - 0.5) * 2.0), 2.2);
	ALBEDO = col * power * m * (1.0 + beat * beat_k + heat * heat_k);
}
