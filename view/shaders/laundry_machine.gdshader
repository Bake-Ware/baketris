shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "laundry.gdshaderinc"
uniform float danger = 0.0;
varying flat vec4 inst;           // r a seed, g 1: a dryer
varying vec3 op;
varying vec3 on;
varying vec3 vw;
// A machine from in front, its drum looked into as deep as it is: the wash goes round in there.
void vertex() {
	inst = INSTANCE_CUSTOM;
	op = VERTEX;
	on = NORMAL;
	VERTEX.xy += lc_shake(inst.r) / vec2(5.4, 6.0);
	vw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
}
float rnd(float x) { return fract(sin(x * 91.7 + 3.1) * 4375.85); }
vec3 inside(vec2 q, vec2 d, float dry) {
	float sp = spin * (0.85 + 0.35 * inst.r) + inst.r * 17.0;
	vec3 glow = dry > 0.5 ? vec3(1.0, 0.56, 0.22) : vec3(0.34, 0.82, 1.0);
	vec3 party = lc_hue(inst.r * 1.7 + clock * 0.35);
	glow = mix(glow, party * 1.5 + 0.15, drive_ * 0.85);
	const float D = 1.25;
	float A = max(dot(d, d), 1e-4), B = dot(q, d), C = dot(q, q) - 1.0;
	float s = (-B + sqrt(max(B * B - A * C, 0.0))) / A;
	vec3 c;
	if (s < D) {
		vec2 h = q + d * s;
		float a = atan(h.y, h.x) - sp;
		vec2 g = vec2(a / 6.28318 * 30.0, s * 6.5);
		float hole = smoothstep(0.34, 0.22, length(fract(g) - 0.5));
		float fin = smoothstep(0.17, 0.10, abs(fract(a / 6.28318 * 3.0) - 0.5) * 2.0944);
		c = mix(vec3(0.34, 0.38, 0.44), vec3(0.60, 0.64, 0.70), fin) * (0.60 - 0.38 * h.y) * (1.0 - 0.45 * s / D);
		c *= 1.0 - 0.80 * hole * (1.0 - fin);
	} else {
		vec2 h = q + d * D;
		float a = atan(h.y, h.x) - sp, r = length(h), ri = floor(r * 7.0);
		float hole = smoothstep(0.32, 0.20, length(vec2(fract(a / 6.28318 * max(ri * 6.0, 1.0)) - 0.5, fract(r * 7.0) - 0.5))) * step(0.3, r);
		float star = smoothstep(0.10, 0.05, abs(fract(a / 6.28318 * 3.0) - 0.5) * 2.0944 * r) * step(r, 0.8);
		c = vec3(0.19, 0.22, 0.27) * (0.80 - 0.25 * r + 0.5 * star) * (1.0 - 0.7 * hole);
	}
	c *= glow * (1.20 + 0.12 * heat * beat + 0.6 * drive_);
	// the wash goes up with the wall and falls over; in the spin cycle it is flung against it
	for (int i = 0; i < 6; i++) {
		float fi = float(i), hs = rnd(inst.r * 7.0 + fi * 0.37);
		float u = fract(sp / 6.28318 * 0.8 + fi / 6.0 + hs * 0.07);
		float th = mix(-1.9, 0.75, clamp(u / 0.52, 0.0, 1.0));
		vec2 w = vec2(cos(th), sin(th)) * 0.66;
		if (u > 0.52) {
			float k = (u - 0.52) / 0.48;
			w = mix(vec2(0.4829, 0.4499), vec2(-0.2134, -0.6246), k) + vec2(-0.10, 0.62) * k * (1.0 - k) * 2.2;
		}
		float fa = sp + fi * 1.0472;
		w = mix(w, vec2(cos(fa), sin(fa)) * 0.74, clamp(drive_ * 1.6, 0.0, 1.0));
		vec2 l = q + d * (0.30 + 0.11 * fi) - w;
		float r = length(l);
		if (r > 0.60) continue;
		float ra = sp * (0.6 + hs) + fi * 2.0;
		l = mat2(vec2(cos(ra), sin(ra)), vec2(-sin(ra), cos(ra))) * l;
		float an = atan(l.y, l.x);
		float lump = (0.31 + 0.10 * hs) * (1.0 + 0.22 * sin(an * 2.0 + hs * 9.0) + 0.12 * sin(an * 5.0 + hs * 30.0 + sp));
		if (r < lump) {
			vec3 cl = lc_print(l * 2.0 + hs * 7.0, fract(inst.r * 3.0 + fi * 0.29 + 0.03), 9);
			float fold = 0.5 + 0.5 * sin(l.x * 24.0 + 5.0 * vnoise(l * 7.0 + hs * 20.0) + fi);
			cl *= (0.50 + 0.50 * fold) * (1.10 - 0.65 * smoothstep(0.35, 1.0, r / lump));
			c = mix(cl * mix(vec3(1.0), glow, 0.35) * (0.95 + 0.4 * drive_), c, smoothstep(0.92, 1.0, r / lump));
		}
	}
	if (dry < 0.5) {                                     // water, and what floats on it
		float lv = -0.34 + 1.1 * danger - 0.5 * drive_ + 0.05 * sin(q.x * 5.0 + spin * 2.0) + 0.06 * sin(q.x * 2.0 - spin * 1.3);
		float un = smoothstep(0.02, -0.02, q.y - lv);
		c = mix(c, c * vec3(0.35, 0.80, 1.0) + vec3(0.01, 0.10, 0.18), un * 0.75);
		float sud = smoothstep(0.10 + 0.05 * sin(q.x * 11.0) + 0.04 * sin(q.x * 23.0 + 1.0), 0.0, abs(q.y - lv - 0.03));
		vec2 g = q * 9.0 + vec2(0.0, spin * 0.3);
		c = mix(c, vec3(0.80, 0.93, 1.0) * (0.70 + 0.3 * vnoise(g * 1.4)), sud * 0.92);
		vec2 bc = floor(g), bf = fract(g) - 0.5;
		float br = length(bf) - 0.22 - 0.16 * hash21(bc);
		c += vec3(0.4, 0.75, 0.9) * smoothstep(0.08, 0.0, abs(br)) * un * step(0.55, hash21(bc + 3.0)) * 0.45;
	}
	return c * smoothstep(1.0, 0.88, length(q) * 0.98);
}
void fragment() {
	vec2 p = op.xy * vec2(5.4, 6.0);
	float dry = inst.g;
	float px = fwidth(p.x) + fwidth(p.y);
	vec3 trim = dry > 0.5 ? vec3(0.86, 0.20, 0.16) : vec3(0.03, 0.42, 0.42);
	vec3 enamel = dry > 0.5 ? vec3(0.84, 0.66, 0.52) : vec3(0.58, 0.76, 0.72);
	vec3 c = enamel;
	if (on.z < 0.6) {
		c *= on.y > 0.5 ? 0.80 : on.y < -0.5 ? 0.10 : 0.30;
	} else {
		float w = max(abs(p.x) - 2.7, abs(p.y) - 3.0);                          // lit from above, dull towards its edges, a sheen down one side
		c *= 0.58 + 0.060 * (p.y + 3.0);
		c *= 1.0 - 0.55 * smoothstep(-0.40, 0.02, w);
		c += 0.10 * smoothstep(0.30, 0.0, abs(p.x + 2.05 + p.y * 0.06));
		// the board on top
		float bd = lc_box(p - vec2(0.0, 2.28), vec2(2.42, 0.48), 0.14);
		c *= 1.0 - 0.45 * smoothstep(0.10, 0.0, abs(bd));
		c = mix(c, trim * (0.55 + 0.18 * p.y), smoothstep(px, -px, bd));
		float dr = lc_box(p - vec2(-1.55, 2.28), vec2(0.72, 0.30), 0.08);
		c = mix(c, enamel * (0.55 + 0.55 * smoothstep(1.9, 2.7, p.y)), smoothstep(px, -px, dr));
		c *= 1.0 - 0.5 * smoothstep(0.05 + px, 0.0, abs(dr));
		c = mix(c, enamel * 0.30, smoothstep(px, -px, lc_box(p - vec2(-1.55, 2.14), vec2(0.34, 0.06), 0.05)));
		vec2 q = p - vec2(-0.15, 2.28);
		float r = length(q);
		c = mix(c, vec3(0.92), smoothstep(px, -px, abs(r - 0.42) - 0.02) * step(0.5, fract(atan(q.y, q.x) * 1.9099)));
		c = mix(c, vec3(0.80, 0.84, 0.87) * (0.60 + 0.9 * q.y), smoothstep(px, -px, r - 0.32));
		float pg = spin * 0.4 + inst.r * 9.0, pa = -(floor(pg) + smoothstep(0.7, 1.0, fract(pg))) * 0.5236;
		c = mix(c, vec3(0.80, 0.06, 0.10), smoothstep(px, -px, lc_seg(q, vec2(0.0), vec2(sin(pa), cos(pa)) * 0.26) - 0.045));
		// a window with bars that dance, four lamps
		float sc = lc_box(p - vec2(1.35, 2.38), vec2(0.86, 0.22), 0.06);
		vec3 lit = mix(vec3(0.20, 1.0, 0.65), vec3(1.0, 0.16, 0.12), step(0.45, danger));
		if (sc < 0.0) {
			float bx = floor((p.x - 0.49) * 7.0), bh = 0.08 + 0.32 * vnoise(vec2(bx * 3.1 + inst.r * 40.0, clock * 4.0 + heat_t * 2.0)) * (0.7 + 0.2 * heat + 0.4 * beat);
			c = vec3(0.005, 0.03, 0.04) + lit * step(p.y - 2.18, bh) * step(0.18, fract((p.x - 0.49) * 7.0)) * step(0.25, fract(p.y * 18.0)) * 0.95;
		}
		for (int i = 0; i < 4; i++) {
			float a = length(p - vec2(0.72 + 0.42 * float(i), 1.98)) - 0.075;
			float l = step(0.5, fract(float(i) * 0.25 + floor(clock * 2.0 + inst.r * 8.0) * 0.25 + 0.13)) * (1.0 - danger) + danger * step(0.5, fract(clock * 2.5));
			c = mix(c, mix(vec3(0.12), i == 3 || danger > 0.5 ? vec3(1.3, 0.2, 0.1) : vec3(1.3, 0.85, 0.20), l), smoothstep(px, -px, a));
			c += vec3(1.0, 0.6, 0.2) * exp(-max(a, 0.0) * 16.0) * l * 0.20;
		}
		// slots, a coin box
		float vt = lc_box(p - vec2(-1.75, -2.55), vec2(0.62, 0.20), 0.04);
		c = mix(c, enamel * 0.16, smoothstep(px, -px, vt) * step(0.5, fract(p.x * 6.0)));
		float cb = lc_box(p - vec2(2.10, -2.45), vec2(0.30, 0.30), 0.06);
		c = mix(c, vec3(0.60, 0.63, 0.68) * (1.1 + 0.5 * (p.y + 2.4)), smoothstep(px, -px, cb));
		c = mix(c, vec3(0.02), smoothstep(px, -px, lc_box(p - vec2(2.10, -2.38), vec2(0.03, 0.12), 0.02)));
		// the drum behind its hole
		vec2 o = p - vec2(0.0, -0.40);
		float R = length(o);
		c *= 1.0 - 0.60 * smoothstep(0.60, 0.0, R - 2.0) * step(2.0, R) * (0.6 - 0.4 * o.y / max(R, 0.01));
		if (R < 2.05) c = vec3(0.030, 0.034, 0.045) * (1.0 + 2.4 * smoothstep(0.10, 0.0, abs(R - 1.76)));
		if (R < 1.68) c = mix(inside(o / 1.68, vw.xy / max(-vw.z, 0.1), dry), c, smoothstep(1.63, 1.68, R));
	}
	ALBEDO = shown(c);
}
