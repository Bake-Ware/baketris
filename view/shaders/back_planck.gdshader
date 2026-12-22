shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	// the foam that space is, down here
	float T = clock * 0.25 + heat_t * 0.2;
	vec2 p = q * 2.2;
	float v = 0.0, a = 0.55;
	float d1 = 9.0, d2 = 9.0;
	vec2 i = floor(p * 1.6), f = fract(p * 1.6);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 cxy = vec2(float(x), float(y));
		vec2 h = vec2(ihash(i + cxy), ihash(i + cxy + 41.0));
		float d = length(cxy + 0.5 + 0.42 * sin(T * 1.5 + 6.28 * h) - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) d2 = d;
	}
	float cellw = exp(-(d2 - d1) * 9.0);
	float n = ifbm(p * 1.4 + vec2(ifbm(p + T * 0.4), ifbm(p + 7.0 - T * 0.3)) * 1.8);
	c = mix(vec3(0.010, 0.006, 0.030), vec3(0.10, 0.03, 0.17), smoothstep(0.3, 0.75, n));
	c += vec3(0.30, 0.14, 0.45) * cellw * 0.22 * (0.6 + 0.4 * heat) + vec3(0.85, 0.55, 0.18) * pow(n, 4.0) * 0.45;
	c += vec3(1.0, 0.8, 0.45) * pow(cellw, 6.0) * 0.18 * (1.0 + beat * heat);
	c *= smoothstep(2.2, 0.5, length(q));
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
