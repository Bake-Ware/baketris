shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
uniform int what = 0;             // 0 a rocket, 1 a joystick, 2 a ringed planet, 3 a glass with a straw, 4 an arrow of bulbs
uniform vec3 a : source_color = vec3(1.0, 0.2, 0.5);
uniform vec3 b : source_color = vec3(0.2, 0.8, 1.0);
uniform float sd = 0.0;
uniform float drive = 0.0;
uniform float boom_ = 99.0;
// Signs of bent tubes on the wall: d.x how far from the tubes of one colour, d.y of the other.
float sg(vec2 p, vec2 q, vec2 r) { vec2 d = r - q; return length(p - q - d * clamp(dot(p - q, d) / dot(d, d), 0.0, 1.0)); }
float bx(vec2 p, vec2 h, float r) { vec2 q = abs(p) - h + r; return abs(length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.4, -2.4);
	vec2 d = vec2(9.0);
	float T = clock * 1.4 + heat_t * 0.7;
	float k = floor(mod(T, 3.0));
	if (what == 0) {
		vec2 q = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * p;
		float w = 0.26 * (1.0 - pow(clamp((q.y + 0.35) / 1.15, 0.0, 1.0), 2.2));
		d.x = q.y > -0.35 && q.y < 0.80 ? abs(abs(q.x) - w) * 0.9 : 9.0;
		d.x = min(d.x, sg(q, vec2(-0.26, -0.35), vec2(0.26, -0.35)));
		d.x = min(d.x, abs(length(q - vec2(0.0, 0.22)) - 0.10));
		d.x = min(d.x, min(sg(vec2(abs(q.x), q.y), vec2(0.26, -0.05), vec2(0.50, -0.45)), sg(vec2(abs(q.x), q.y), vec2(0.50, -0.45), vec2(0.24, -0.35))));
		for (int i = 0; i < 3; i++) d.y = min(d.y, abs(float(i) - k) < 0.5 || drive > 0.5 ? sg(vec2(abs(q.x), q.y), vec2(0.0, -0.62 - 0.18 * float(i)), vec2(0.17 - 0.04 * float(i), -0.48 - 0.16 * float(i))) : 9.0);
	} else if (what == 1) {
		float lean = (k - 1.0) * 0.32;
		vec2 t = vec2(lean, 0.42);
		d.x = min(sg(p, vec2(0.0, -0.35), t), 9.0);
		d.y = abs(length(p - t - vec2(lean * 0.25, 0.15)) - 0.19);
		d.x = min(d.x, bx(p - vec2(0.0, -0.58), vec2(0.72, 0.22), 0.10));
		d.y = min(d.y, abs(length(p - vec2(0.45, -0.56)) - 0.075));
	} else if (what == 2) {
		d.x = abs(length(p) - 0.42);
		d.x = min(d.x, max(abs(p.y - 0.14 - 0.05 * sin(p.x * 6.0)), abs(p.x) - 0.38) );
		vec2 q = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * p;
		float ring = abs(length(q * vec2(0.42, 1.55)) - 0.42);
		d.y = q.y > 0.0 && length(p) < 0.46 ? 9.0 : ring;
		vec2 m = vec2(cos(T * 0.7), sin(T * 0.7) * 0.27) * 0.98;
		d.y = min(d.y, abs(length(q - m) - 0.06));
	} else if (what == 3) {
		d.x = min(min(sg(vec2(abs(p.x), p.y), vec2(0.42, 0.45), vec2(0.0, -0.10)), sg(p, vec2(-0.42, 0.45), vec2(0.42, 0.45))), min(sg(p, vec2(0.0, -0.10), vec2(0.0, -0.70)), sg(p, vec2(-0.25, -0.70), vec2(0.25, -0.70))));
		d.y = min(sg(p, vec2(-0.05, 0.02), vec2(0.30, 0.85)), abs(length(p - vec2(-0.24, 0.52)) - 0.11));
		for (int i = 0; i < 3; i++) d.y = min(d.y, abs(length(p - vec2(-0.05 + 0.07 * float(i - 1), 0.16 + 0.10 * mod(float(i) + k, 3.0))) - 0.03));
	} else {
		float s = 1.0;
		vec2 q = p;
		d.x = min(min(sg(q, vec2(-0.75, 0.20), vec2(0.15, 0.20)), sg(q, vec2(-0.75, -0.20), vec2(0.15, -0.20))), min(sg(vec2(q.x, abs(q.y)), vec2(0.15, 0.20), vec2(0.15, 0.48)), sg(vec2(q.x, abs(q.y)), vec2(0.15, 0.48), vec2(0.80, 0.0))));
		d.x = min(d.x, sg(q, vec2(-0.75, 0.20), vec2(-0.75, -0.20)));
		vec2 g = vec2(fract((q.x + 0.75) * 5.0) - 0.5, q.y * 5.0);
		if (abs(q.y) < 0.1 && q.x > -0.72 && q.x < 0.58) d.y = mod(floor((q.x + 0.75) * 5.0) - floor(T * 4.0), 3.0) < 1.0 ? abs(length(g) - 0.2) * 0.2 : 9.0;
	}
	float px = fwidth(p.x);
	float bad = 1.0 - 0.75 * step(0.90, ihash(vec2(floor(clock * 0.7), sd))) * step(ihash(vec2(floor(clock * 21.0), sd + 3.0)), 0.5);
	float on_ = bad * (1.0 - smoothstep(0.02, 0.1, boom_) * smoothstep(1.4 + sd * 0.1, 1.1 + sd * 0.1, boom_ + 0.25 * step(0.5, fract(clock * 13.0)))) * (0.88 + 0.14 * beat * (0.5 + 0.4 * heat));
	const float W = 0.026;
	vec2 core = smoothstep(vec2(W + px), vec2(W - px), d), glow = exp(-d * 9.0) * 0.55 + exp(-d * 3.0) * 0.18;
	vec3 c = lin(a) * (glow.x + core.x * 0.9) + lin(b) * (glow.y + core.y * 0.9) + vec3(1.0) * (smoothstep(W * 0.75, 0.0, d.x) + smoothstep(W * 0.75, 0.0, d.y)) * 0.55;
	c *= on_;
	float off = max(core.x, core.y);
	c += off * 0.05;
	ALBEDO = shown(c);
	vec2 e = smoothstep(1.2, 0.85, abs(p));
	ALPHA = clamp(max(max(c.r, max(c.g, c.b)) * 1.25, off), 0.0, 1.0) * e.x * e.y;
}
