shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
// Lamplight, warm and a little soft. All out the picture is a mug too full: a head of foam along its top that runs over, air going up at its
// sides. Four lines: somebody pours; it fills up with gold, foam first, and is drunk again.
uniform float wave = 0.0;               // 1..0 since a blast
uniform float drive = 0.0;
// a cushion of foam: how thick at q (y down from its upper side), its lower edge about at len
float suds(vec2 q, float len, float k) {
	float best = -1.0;
	for (int o = 0; o < 2; o++) {
		float f = o == 0 ? 7.0 : 13.0, x = q.x * f + float(o) * 3.3 + k;
		for (int i = -1; i <= 1; i++) {
			float n = floor(x) + float(i), r = ph(vec2(n, 7.0 + float(o) * 9.0)), r2 = ph(vec2(n, 23.0 + k));
			float run = fract(clock * (0.016 + 0.018 * r) + heat_t * 0.006 + r2);
			float l = len * (0.55 + 0.35 * r) + (r2 > 0.62 && o == 0 ? len * (0.5 + 1.3 * run) : 0.0) + 0.004 * sin(clock * 1.6 + r * 30.0);
			vec2 d = vec2(x - n - 0.5 - 0.3 * (r - 0.5), max(q.y - l, 0.0) * f) / (0.62 + 0.25 * r2);
			best = max(best, 1.0 - length(d));
		}
	}
	return best;
}
vec3 foam_(vec2 q, float h, vec2 g) {
	vec3 n = normalize(vec3(-g * 0.05, 1.0));
	float l = clamp(0.62 - 0.45 * n.y - 0.25 * n.x, 0.0, 1.0);
	vec3 c = mix(vec3(0.86, 0.54, 0.20), vec3(1.22, 1.10, 0.86), l);
	vec2 b = (q + 0.02 * vec2(pn(q * 5.0), pn(q * 5.0 + 7.0))) * mix(34.0, 70.0, step(0.5, pn(q * 3.0))), i = floor(b);
	float r = ph(i), d = length(fract(b) - 0.5 - 0.2 * vec2(sin(r * 40.0), cos(r * 60.0)));
	c *= 1.0 - 0.16 * step(0.45, r) * smoothstep(0.30, 0.18, d) + 0.10 * step(0.45, r) * smoothstep(0.12, 0.0, length(fract(b) - 0.44));
	return c * (0.90 + 0.14 * pn(q * 14.0));
}
float air(vec2 q, float f, float v) {
	vec2 g = q * f;
	float n = floor(g.x), r = ph(vec2(n, 3.0));
	g.y += clock * v * (0.6 + 0.8 * r) + heat_t * 0.3 + r * 17.0;
	g.x += 0.16 * sin(g.y * 1.7 + r * 9.0);
	float r2 = ph(vec2(n, floor(g.y)));
	float d = length(vec2(fract(g.x), fract(g.y)) - 0.5) - 0.10 - 0.16 * r2;
	return step(0.55, r2) * (smoothstep(0.05, 0.0, abs(d)) * 0.7 + smoothstep(0.0, -0.2, d) * 0.25);
}
void fragment() {
	vec2 uv = UV, q = vec2(uv.x * 1.6, uv.y);
	float w = in_play(uv, 0.02), o = 1.0 - w;
	float t = 1.0 - wave, full = 0.0, ys = 2.0;
	if (wave > 0.0) {
		full = smoothstep(0.02, 0.26, t) * smoothstep(1.0, 0.50, t);
		ys = 1.12 - 1.30 * full + (0.030 * sin(q.x * 7.0 + t * 22.0) + 0.016 * sin(q.x * 15.0 - t * 31.0)) * smoothstep(0.0, 0.2, full);
	}
	float in_ = smoothstep(0.0, 0.004, q.y - ys) * o;
	if (in_ > 0.0) uv += o * vec2(sin(q.y * 30.0 + t * 20.0), cos(q.x * 26.0 + t * 16.0)) * 0.006;
	vec3 c = textureLod(TEXTURE, uv, 0.0).rgb, fc = vec3(0.0);
	float fa = 0.0;                                                          // foam lies over the light of the room
	if (o > 0.0) {
		vec3 hi = vec3(0.0), av = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.7854 + 0.3;
			vec3 s = textureLod(TEXTURE, uv + vec2(cos(a) * 0.625, sin(a)) * (i % 2 == 0 ? 0.011 : 0.0045), 0.0).rgb;
			hi += max(s - 0.58, 0.0);
			av += s;
		}
		c = mix(c, av * 0.125, 0.18 * o);
		c += hi * 0.09 * vec3(1.0, 0.72, 0.38) * o;
		c = mix(c, c * vec3(1.06, 0.98, 0.84), 0.8 * o);
	}
	if (drive > 0.0 && o > 0.0) {
		float side = smoothstep(0.30, 0.50, abs(UV.x - 0.5));
		c = mix(c, c * vec3(1.15, 0.86, 0.45) + vec3(0.10, 0.045, 0.0), 0.45 * drive * o);
		c += vec3(1.0, 0.72, 0.25) * air(q, 17.0, 2.2) * 0.42 * drive * o * (0.35 + 0.65 * side);
		float len = 0.105 * drive, e = 0.004, h = suds(q, len, 0.0) - (1.0 - drive);
		c *= 1.0 - 0.40 * smoothstep(-0.35, 0.0, h) * o;
		if (h > 0.0) {
			vec2 g = vec2(suds(q + vec2(e, 0.0), len, 0.0) - h, suds(q + vec2(0.0, e), len, 0.0) - h) / e;
			fc = foam_(q, h, clamp(g, vec2(-22.0), vec2(22.0)));
			fa = smoothstep(0.0, 0.05, h) * o;
		}
	}
	if (full > 0.0 && o > 0.0) {
		float dp = q.y - ys;
		vec3 b = c * vec3(1.05, 0.62, 0.14) + mix(vec3(0.62, 0.32, 0.02), vec3(0.34, 0.12, 0.0), clamp(dp, 0.0, 1.0)) * 0.62;
		b += vec3(1.0, 0.80, 0.35) * (air(q, 13.0, 5.0) + air(q + 3.7, 24.0, 7.0) * 0.6) * 0.6;
		c = mix(c, b, in_ * 0.92);
		float up = -dp + 0.03, e = 0.004;                                  // its head
		vec2 s = vec2(q.x + 0.05 * sin(t * 9.0), up);
		float h = suds(s, 0.085, 5.0);
		if (up > -0.02 && h > 0.0) {
			vec2 g = vec2(suds(s + vec2(e, 0.0), 0.085, 5.0) - h, h - suds(s + vec2(0.0, e), 0.085, 5.0)) / e;
			float k = smoothstep(0.0, 0.05, h) * smoothstep(-0.02, -0.005, up) * o;
			fc = mix(fc, foam_(q, h, clamp(g, vec2(-22.0), vec2(22.0))), k);
			fa = max(fa, k);
		}
	}
	c = world(c, UV);
	COLOR = vec4(mix(c, fc * (0.80 - 0.25 * mood.x), fa), 1.0);
}
