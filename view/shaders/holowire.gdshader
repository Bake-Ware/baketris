shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
#include "common.gdshaderinc"
// light only: edges, lines across, a shake now and then
uniform vec3 col : source_color = vec3(0.2, 0.9, 1.0);
uniform vec2 grid = vec2(12.0, 8.0);
uniform float power = 0.7;
varying vec3 wp;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = floor(clock * 8.0);
	float row = floor(w.y * 2.0);
	w.x += (ihash(vec2(row, t)) - 0.5) * 0.9 * step(0.96 - 0.02 * heat, ihash(vec2(row + 3.0, t)));
	wp = w;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	vec2 g = abs(fract(UV * grid) - 0.5);
	float ln = smoothstep(0.42, 0.49, max(g.x, g.y));
	float fr = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	float scan = 0.55 + 0.45 * step(0.45, fract(wp.y * 5.0 - clock * 1.2));
	float sw = pow(max(0.0, 1.0 - abs(fract(wp.y * 0.05 - clock * 0.15) - 0.5) * 10.0), 2.0);
	float fl = 0.88 + 0.12 * step(0.1, fract(sin(floor(clock * 11.0) * 5.1 + wp.z) * 431.0));
	ALBEDO = col * (ln * 0.75 + fr * 0.6 + 0.05 + sw * 0.6) * scan * fl * power * (1.0 + 0.25 * heat + 0.4 * beat * heat * 0.4);
}
