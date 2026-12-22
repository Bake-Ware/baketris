shader_type spatial;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = fbm(wp.xz * 0.9);
	float oil = smoothstep(0.55, 0.62, fbm(wp.xz * 0.30 + 3.0));
	ALBEDO = mix(vec3(0.16, 0.155, 0.15) * (0.5 + n), vec3(0.015, 0.014, 0.018), oil);
	ROUGHNESS = mix(0.85, 0.12, oil);
	METALLIC = oil * 0.3;
	ALBEDO = shown(ALBEDO);
}
