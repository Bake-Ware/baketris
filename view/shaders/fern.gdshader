shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "common.gdshaderinc"
// a frond, bent and stirred
uniform vec3 col : source_color = vec3(0.1, 0.3, 0.1);
uniform vec3 tip : source_color = vec3(0.5, 0.7, 0.2);
uniform float bend = 0.5;
varying vec2 u;
void vertex() {
	u = UV;
	float k = 1.0 - UV.y;
	VERTEX.z += k * k * bend * 3.0;
	VERTEX.y -= k * k * bend * 1.6;
	VERTEX.x += sin((clock * 1.2 + heat_t * 0.8) + MODEL_MATRIX[3].x * 1.3 + k * 2.0) * 0.14 * k * (1.0 + 0.6 * heat);
}
void fragment() {
	vec2 p = vec2((u.x - 0.5) * 2.0, 1.0 - u.y);
	float w = 0.95 * sin(min(p.y * 3.0 + 0.15, 3.0)) * (1.1 - p.y * 0.6);
	float lf = abs(fract(p.y * 13.0 - abs(p.x) * 1.5) - 0.5);
	float m = step(abs(p.x), w) * step(lf, 0.36) + step(abs(p.x), 0.05);
	if (m < 0.5) discard;
	ALBEDO = mix(col, tip, clamp(p.y * 0.8 + 0.3 * (1.0 - lf * 2.0) - 0.3, 0.0, 1.0)) * (0.75 + 0.4 * (1.0 - abs(p.x)));
}
