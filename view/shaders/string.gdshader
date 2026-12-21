shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
#include "common.gdshaderinc"
// a closed string, as a ring that shakes in many ways at once
uniform vec3 col : source_color = vec3(1.0, 0.8, 0.4);
uniform float id = 0.0;
uniform float power = 0.8;
void vertex() {
	float an = atan(VERTEX.z, VERTEX.x);
	float T = clock * 1.1 + heat_t * 0.8;
	float n = 2.0 + mod(id, 5.0);
	vec3 o = vec3(cos(an), 0.0, sin(an));
	float a = 0.20 * sin(T * 1.3 + id) * cos(an * n) + 0.12 * sin(T * 2.1 + id * 2.0) * cos(an * (n + 2.0) + 1.0);
	float b = 0.35 * sin(T + id * 1.7) * sin(an * n + T * 0.3) + 0.2 * cos(T * 1.7) * sin(an * (n + 3.0));
	VERTEX += o * a * 1.6 * (0.7 + 0.3 * heat) + vec3(0.0, b * (0.7 + 0.35 * heat + 0.3 * beat * heat * 0.4), 0.0);
}
void fragment() {
	float e = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = col * power * (0.35 + 0.65 * e) * (1.0 + 0.3 * heat * beat);
}
