shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
#include "common.gdshaderinc"
uniform vec3 col : source_color = vec3(0.4, 0.9, 1.0);
uniform float tail = 0.0;
void vertex() {
	float k = tail > 0.5 ? (0.5 - UV.y) : 0.0;
	if (tail > 0.5) VERTEX.x += sin(clock * 2.0 + UV.y * 9.0 + MODEL_MATRIX[3].x * 5.0) * UV.y * 0.35;
	else VERTEX.xz *= 1.0 + 0.10 * sin(clock * 2.2 + MODEL_MATRIX[3].x) * (1.0 - UV.y);
}
void fragment() {
	float f = pow(clamp(1.0 - abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.5);
	float m = tail > 0.5 ? (1.0 - UV.y) * smoothstep(0.5, 0.1, abs(UV.x - 0.5)) * 0.5 : 0.12 + f * 0.8 + 0.25 * pow(abs(sin(UV.x * 25.13)), 8.0);
	ALBEDO = col * m * (0.35 + 0.16 * heat + 0.25 * beat * (0.3 + heat * 0.3));
}
