shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	// the same fold over and over, six depths of it, coming nearer for ever
	float T = clock * 0.035 + heat_t * 0.030;
	float an = (clock + heat_t * 0.6) * 0.05;
	for (int l = 0; l < 4; l++) {
		float f = fract(float(l) / 4.0 + T);
		float sc = exp2(mix(0.6, -3.2, f));
		float a = an + float(l) * 1.1;
		vec2 p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q * sc + vec2(0.31, 0.17) * float(l);
		p = abs(fract(p * 0.5 + 0.5) * 2.0 - 1.0);
		float tr = 9.0, tl = 9.0, e = 0.0;
		vec2 k = vec2(0.66 + 0.05 * sin(clock * 0.21), 0.78 + 0.04 * cos(clock * 0.17)) + 0.02 * beat * heat;
		for (int i = 0; i < 6; i++) {
			p = abs(p) / clamp(dot(p, p), 0.06, 1.6) - k;
			tr = min(tr, length(p));
			float ln = min(abs(p.x), abs(p.y));
			if (ln < tl) { tl = ln; e = float(i); }
		}
		float w = smoothstep(0.0, 0.25, f) * smoothstep(1.0, 0.62, f);
		vec3 pal = 0.5 + 0.5 * cos(6.2832 * (e * 0.13 + f * 0.8 + clock * 0.03 + vec3(0.62, 0.82, 0.30)));
		c += pal * (exp(-tl * 26.0) * 0.50 + exp(-tr * 16.0) * 1.2) * w * (0.36 + 0.10 * heat + 0.20 * beat * heat * 0.4);
		c += vec3(0.05, 0.015, 0.12) * exp(-tr * 1.5) * w;
	}
	c = c * c * 1.5 + c * 0.22;
	c = c / (1.0 + 0.45 * c);
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
