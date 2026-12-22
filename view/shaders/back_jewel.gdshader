shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	// velvet in folds, a vault's light on it
	float f = q.x * 5.0 + 0.5 * sin(q.y * 2.0 + q.x) + 0.15 * sin(clock * 0.3 + q.y * 3.0);
	float fold = 0.5 + 0.5 * sin(f * 2.0 + 0.6 * sin(f));
	float nap = inoise(q * 160.0) * 0.5 + 0.5 * inoise(q * vec2(80.0, 30.0));
	c = mix(vec3(0.030, 0.004, 0.030), vec3(0.24, 0.015, 0.11), pow(fold, 1.6)) * (0.75 + 0.35 * nap);
	c += vec3(0.6, 0.25, 0.4) * pow(fold, 9.0) * 0.22;
	float l = exp(-length((q - vec2(0.0, 0.9)) * vec2(0.9, 0.7)) * 1.2);
	c *= 0.45 + 1.3 * l;
	// light off the stones, thrown about
	vec2 p = q * 3.0;
	float T = (clock + heat_t) * 0.25;
	vec2 g = floor(p * 1.6), h = fract(p * 1.6) - 0.5;
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		vec2 o = vec2(sin(T * (1.0 + ihash(g + fi)) + ihash(g + 4.0 + fi) * 6.28), cos(T * (0.8 + ihash(g + 2.0)) + ihash(g + 9.0 + fi) * 6.28)) * 0.3;
		vec2 d = h - o;
		float a = ihash(g + fi * 5.0) * 3.14;
		d = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d;
		float m = smoothstep(0.16, 0.0, abs(d.x) * 1.0 + abs(d.y) * 4.0);
		vec3 pc = 0.5 + 0.5 * cos(6.2832 * (ihash(g + 7.0 + fi) + d.x * 2.0 + vec3(0.0, 0.33, 0.67)));
		c += pc * m * 0.35 * (0.5 + 0.5 * heat * 0.5 + 0.5 * beat * heat * 0.4);
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
