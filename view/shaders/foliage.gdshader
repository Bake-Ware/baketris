shader_type spatial;
render_mode cull_disabled;
#include "common.gdshaderinc"
uniform vec3 col_a : source_color = vec3(0.85, 0.35, 0.45);
uniform vec3 col_b : source_color = vec3(0.98, 0.72, 0.76);
uniform float wind = 0.0;
varying flat float sd;
void vertex() {
	sd = hash31(MODEL_MATRIX[3].xyz);
	VERTEX += vec3(sin((clock + heat_t * 0.5) + sd * 30.0), cos(clock * 0.8 + sd * 20.0), 0.0) * 0.10 * (1.0 + 0.4 * heat) + vec3(1.0, 0.25, 0.0) * wind * (0.30 + 0.22 * sin(clock * 11.0 + sd * 40.0));
}
void fragment() {
	if (length(UV - 0.5) > 0.36 + 0.12 * sin(atan(UV.y - 0.5, UV.x - 0.5) * 5.0)) discard;
	ALBEDO = mix(col_a, col_b, sd);
	ROUGHNESS = 0.9;
	EMISSION = mix(col_a, col_b, sd) * (0.08 + 0.10 * heat);
}
