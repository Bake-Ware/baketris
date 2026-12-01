shader_type spatial;
#include "common.gdshaderinc"
uniform vec3 col_a : source_color = vec3(0.10, 0.075, 0.06);
uniform vec3 col_b : source_color = vec3(0.20, 0.15, 0.11);
uniform float wet = 0.8;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float pl = floor(wp.x * 0.55);
	float g = fbm(vec2(wp.x * 4.0 + pl * 9.0, wp.z * 0.5));
	float gap = smoothstep(0.05, 0.0, abs(fract(wp.x * 0.55) - 0.5) - 0.46);
	ALBEDO = mix(col_a, col_b, g) * mix(0.35, 1.0, gap);
	float pud = smoothstep(0.45, 0.6, fbm(wp.xz * 0.35));
	ROUGHNESS = mix(0.8, 0.06, pud * wet);
	METALLIC = 0.0;
	SPECULAR = 0.7;
}
