shader_type spatial;
#include "common.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = 1e3;
	vec2 st[5] = {vec2(-11.5, -4.0), vec2(12.5, -5.5), vec2(-18.0, -13.0), vec2(19.0, -15.0), vec2(9.0, -14.0)};
	for (int i = 0; i < 5; i++) d = min(d, length((wp.xz - st[i]) * vec2(1.0, 1.3)) - 1.6);
	float row = sin(wp.z * 5.0);
	float rings = sin(d * 5.0);
	float k = mix(rings, row, smoothstep(3.0, 4.2, d));
	float n = vnoise(wp.xz * 30.0);
	ALBEDO = mix(vec3(0.46, 0.43, 0.38), vec3(0.70, 0.67, 0.60), 0.5 + 0.5 * k) * (0.85 + 0.15 * n);
	ROUGHNESS = 1.0;
	EMISSION = vec3(1.0, 0.45, 0.15) * heat * 0.015 * (0.5 + 0.5 * k) * (0.6 + beat);
}
