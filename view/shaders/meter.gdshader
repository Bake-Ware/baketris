shader_type spatial;
render_mode unshaded, fog_disabled;
#include "common.gdshaderinc"
uniform float fill = 0.0;
uniform vec3 c0 : source_color = vec3(0.2, 0.8, 0.9);
uniform vec3 c1 : source_color = vec3(1.0, 0.75, 0.2);
uniform vec3 c2 : source_color = vec3(1.0, 0.25, 0.1);
varying float y;
void vertex() { y = VERTEX.y / 18.0 + 0.5; }
void fragment() {
	vec3 c = y < 0.5 ? mix(c0, c1, y * 2.0) : mix(c1, c2, y * 2.0 - 1.0);
	float on = smoothstep(fill + 0.004, fill - 0.004, y);
	float flow = 0.7 + 0.3 * sin(y * 70.0 - (clock * 4.0 + heat_t * 5.0));
	float tick = 0.0;
	tick += smoothstep(0.004, 0.002, abs(y - 0.25)) + smoothstep(0.004, 0.002, abs(y - 0.55));
	float tip = smoothstep(0.03, 0.0, abs(y - fill)) * step(0.005, fill);
	ALBEDO = c * on * flow * (0.65 + 0.12 * heat + 0.25 * beat) + vec3(1.0) * tip * 0.9 + vec3(0.018) + vec3(0.5) * tick * 0.6;
}
