shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	// waves from some slits, over each other; and where they have been found
	float T = clock * 1.6 + heat_t * 0.9;
	float re = 0.0, im = 0.0;
	for (int i = 0; i < 5; i++) {
		float fi = float(i);
		vec2 o = vec2((fi - 2.0) * 0.52 + 0.10 * sin(clock * 0.2 + fi), -1.15 + 0.06 * cos(clock * 0.17 + fi * 2.0));
		float d = length(q - o);
		float a = 1.0 / (0.55 + d);
		re += cos(d * 34.0 - T) * a;
		im += sin(d * 34.0 - T) * a;
	}
	float pr = (re * re + im * im) * 0.11;
	float ph_ = atan(im, re);
	vec3 hue = 0.5 + 0.5 * cos(ph_ + vec3(0.0, 2.1, 4.2));
	c = mix(vec3(0.006, 0.010, 0.040), mix(vec3(0.05, 0.16, 0.45), hue * vec3(0.5, 0.6, 1.0), 0.35), smoothstep(0.05, 1.2, pr) * 0.75);
	vec2 g = floor(q * 90.0);
	float hit = step(1.0 - 0.10 * clamp(pr, 0.0, 1.4) * (1.0 + 0.4 * heat), ihash(g + floor(clock * 2.0 + ihash(g) * 7.0) * 29.0));
	float fd = fract(clock * 2.0 + ihash(g) * 7.0);
	c += vec3(0.75, 0.9, 1.0) * hit * (1.0 - fd) * step(length(fract(q * 90.0) - 0.5), 0.42) * (0.9 + 0.6 * beat * heat * 0.4);
	// levels
	float lv = fract(sqrt(max(q.y + 1.2, 0.0)) * 5.0);
	c += vec3(0.2, 0.4, 0.9) * smoothstep(0.02, 0.0, abs(lv - 0.5) * 0.5) * 0.10 * step(0.8, abs(q.x));
	c *= 0.65 + 0.35 * smoothstep(1.9, 0.6, length(q));
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
