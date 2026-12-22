shader_type spatial;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
uniform float carve = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec2 p = abs(wn.z) > 0.6 ? wp.xy : abs(wn.x) > 0.6 ? wp.zy : wp.xz;
	float n = fbm(p * 1.1);
	vec2 b = p * vec2(0.5, 0.8);
	b.x += mod(floor(b.y), 2.0) * 0.5;
	vec2 f = abs(fract(b) - 0.5);
	float joint = smoothstep(0.47, 0.495, max(f.x, f.y));
	vec3 col = mix(vec3(0.13, 0.12, 0.095), vec3(0.34, 0.31, 0.24), n) * (0.85 + 0.3 * hash21(floor(b)));
	col = mix(col, vec3(0.03, 0.03, 0.025), joint);
	float moss = smoothstep(0.50, 0.68, fbm(p * 0.7 + 5.0) + wn.y * 0.25);
	col = mix(col, vec3(0.07, 0.13, 0.03) * (0.6 + n), moss);
	ALBEDO = col;
	ROUGHNESS = 0.95;
	vec2 g = fract(p * 0.35) - 0.5;
	float gl = carve * smoothstep(0.03, 0.02, abs(max(abs(g.x), abs(g.y)) - 0.28)) * step(0.4, hash21(floor(p * 0.35) + 2.0));
	EMISSION = vec3(1.0, 0.62, 0.18) * gl * (0.06 + 0.35 * heat) * (0.6 + 0.4 * beat);
	ALBEDO = shown(ALBEDO);
	EMISSION = shown(EMISSION);
}
