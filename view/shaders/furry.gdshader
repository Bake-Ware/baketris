shader_type spatial;
#include "common.gdshaderinc"
// something furry and big: cheap, the pass ruffles it
uniform vec3 col : source_color = vec3(0.9, 0.5, 0.3);
uniform vec3 col2 : source_color = vec3(0.7, 0.3, 0.3);
uniform float spots = 0.0;
varying vec3 op;
varying vec3 wn;
void vertex() {
	op = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
	VERTEX += NORMAL * (inoise(VERTEX.xy * 9.0) + inoise(VERTEX.yz * 9.0 + 4.0) - 1.0) * 0.07;
}
void fragment() {
	vec2 u = op.xy + op.zz * 0.4;
	float n = ihash(floor(vec2(u.x * 13.0 + inoise(u * 3.0) * 6.0, u.y * 5.0)));
	float s = smoothstep(0.52, 0.60, inoise(u * 0.8)) * spots;
	vec3 k = mix(col, col2, s) * (0.62 + 0.55 * n);
	float fr = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	ALBEDO = k;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = k * 0.14 + mix(col, vec3(1.0, 0.95, 0.9), 0.5) * fr * 0.40;
}
