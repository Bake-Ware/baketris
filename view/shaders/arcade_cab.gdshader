shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// A cabinet, and what plays on it: eight games that never were, in their attract mode. Parts (UV2.x): 0 the coin door, 1 ledges,
// 2 the panel with the stick, 3 the screen, 5 the lit sign on top, 8 the rest of its skin, 9 its sides, 10 the stick, 11 its ball, 12 buttons.
uniform float boom_ = 99.0;       // s since a blast: the power goes, and each comes back in its own time
uniform float win = 0.0;          // a clear
uniform float drive = 0.0;        // OVERDRIVE: every one of them pays out
uniform float danger = 0.0;
varying flat vec4 inst;           // x the game 0..1, y a seed, z its hue
varying flat float part;
varying vec2 q;
varying vec3 wn;
varying vec3 wp;
void vertex() {
	inst = INSTANCE_CUSTOM;
	part = floor(UV2.x * 20.0 + 0.5);
	q = UV;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
float bx(vec2 p, vec2 a, vec2 b) { return step(a.x, p.x) * step(p.x, b.x) * step(a.y, p.y) * step(p.y, b.y); }

// 64 wide, 72 high, y up
vec3 game(int g, vec2 p, float t, float sd) {
	vec3 c = vec3(0.0);
	float st = floor(t * 12.0) / 12.0;
	if (g == 0) {                                       // a lane over the hills by night, and a snail with a lantern who is late
		float hz = 38.0;
		if (p.y > hz) {
			c = mix(vec3(0.10, 0.34, 0.46), vec3(0.04, 0.05, 0.26), clamp((p.y - hz) / 30.0, 0.0, 1.0));
			c += step(0.988, ihash(p + 7.0)) * vec3(0.8, 0.8, 0.6);
			if (length(p - vec2(50.0, 60.0)) < 6.0 && length(p - vec2(47.0, 62.0)) > 5.5) c = vec3(0.98, 0.95, 0.75);
			if (p.y < hz + 6.0 + 6.0 * sin(p.x * 0.10 + 1.0)) c = vec3(0.05, 0.20, 0.20);
		} else {
			float z = 30.0 / (hz - p.y + 0.6), bend = 26.0 * sin(st * 0.3) / ((hz - p.y) * 0.25 + 2.2);
			float x = (p.x - 32.0 - bend) * z, k = step(0.5, fract(z * 0.8 + t * 0.8));
			c = mix(vec3(0.06, 0.26, 0.12), vec3(0.08, 0.32, 0.14), k);
			if (abs(x) < 17.0) c = vec3(0.52, 0.40, 0.26) * (0.9 + 0.1 * k);
			if (abs(abs(x) - 24.0) < 3.0 && fract(z * 1.6 + t * 1.6) < 0.45) c = vec3(0.80, 0.72, 0.60);
		}
		vec2 s = p - vec2(32.0 + 7.0 * sin(st * 0.6), 10.0);
		if (length(s - vec2(1.0, 6.0)) < 7.5) c = mix(vec3(0.95, 0.45, 0.55), vec3(0.65, 0.20, 0.45), step(0.5, fract(length(s - vec2(1.0, 6.0)) * 0.27)));
		if (abs(s.y + 2.0) < 2.0 && abs(s.x) < 11.0) c = vec3(0.85, 0.80, 0.45);
		if (length(s - vec2(-11.0, 9.0)) < 3.0) c = vec3(1.0, 0.92, 0.45);
		if (abs(s.x + 10.0) < 1.0 && s.y > -1.0 && s.y < 7.0) c = vec3(0.85, 0.80, 0.45);
	} else if (g == 1) {                                // moths round a street lamp that swings
		c = mix(vec3(0.03, 0.01, 0.10), vec3(0.10, 0.03, 0.22), p.y / 72.0);
		vec2 l = vec2(32.0 + 9.0 * sin(t * 1.1), 46.0);
		float lit = 1.0 - smoothstep(0.10, 0.75, abs(p.x - l.x) / max(l.y + 6.0 - p.y, 1.0));
		if (p.y < l.y) c = mix(c, vec3(0.95, 0.72, 0.28), floor(lit * 4.0) / 4.0 * 0.55);
		if (abs(p.x - mix(32.0, l.x, (72.0 - p.y) / 26.0)) < 1.0 && p.y > l.y) c = vec3(0.35, 0.30, 0.45);
		if (abs(p.x - l.x) < 8.0 - (p.y - l.y) * 0.9 && p.y > l.y - 1.0 && p.y < l.y + 7.0) c = vec3(0.20, 0.55, 0.50);
		if (length(p - l + vec2(0.0, 2.0)) < 3.5) c = vec3(1.0, 0.97, 0.75);
		for (int i = 0; i < 7; i++) {
			float fi = float(i), a = st * (0.7 + 0.13 * fi) + fi * 2.1, r = 11.0 + 2.6 * fi;
			vec2 m = floor(l + vec2(cos(a) * r, -6.0 + sin(a * 1.4) * r * 0.75)), d = p - m;
			float fl = 2.0 + 2.5 * mod(floor(t * 9.0) + fi, 2.0);
			if (abs(abs(d.x) - fl * 0.5 - 0.5) < fl * 0.5 && d.y > -1.5 && d.y < 1.0 + abs(d.x) * 0.6) c = mix(vec3(0.95, 0.88, 0.75), hue(fi * 0.15), 0.35);
			if (abs(d.x) < 1.0 && abs(d.y) < 2.0) c = vec3(0.35, 0.22, 0.20);
		}
	} else if (g == 2) {                                // a beanstalk without an end, and a caterpillar in no hurry
		c = mix(vec3(0.05, 0.10, 0.35), vec3(0.20, 0.45, 0.85), p.y / 72.0);
		float y = p.y + t * 7.0, sx = 32.0 + 5.0 * sin(y * 0.07);
		if (length((vec2(mod(p.x + t * 3.0, 40.0), mod(p.y, 30.0)) - vec2(20.0, 15.0)) * vec2(0.5, 1.2)) < 5.0) c = mix(c, vec3(0.75, 0.88, 1.0), 0.45);
		float row = floor(y / 13.0), sd_ = mod(row, 2.0) < 1.0 ? 1.0 : -1.0;
		vec2 f = vec2((p.x - sx) * sd_, mod(y, 13.0) - 6.0 - (p.x - sx) * sd_ * 0.25);
		if (f.x > 0.0 && f.x < 20.0 && abs(f.y) < 4.2 * sin(f.x / 20.0 * 3.14)) c = abs(f.y) < 0.8 ? vec3(0.65, 1.0, 0.45) : vec3(0.20, 0.72, 0.28);
		if (abs(p.x - sx) < 2.6) c = vec3(0.14, 0.52, 0.20) * (p.x > sx ? 0.8 : 1.2);
		for (int i = 0; i < 5; i++) {
			float by = 24.0 + 5.0 * float(i) + 1.6 * sin(st * 4.0 + float(i) * 1.3);
			vec2 b = p - vec2(32.0 + 5.0 * sin((by + t * 7.0) * 0.07) + 4.0, by);
			if (length(b) < 4.0) c = i == 4 ? vec3(1.0, 0.55, 0.30) : mod(float(i), 2.0) < 1.0 ? vec3(0.95, 0.90, 0.35) : vec3(0.95, 0.72, 0.25);
			if (i == 4 && length(b - vec2(1.0, 1.0)) < 1.0) c = vec3(0.05);
		}
	} else if (g == 3) {                                // a flower of glass that turns itself inside out
		vec2 d = p - vec2(32.0, 36.0);
		float r = length(d), an = abs(fract((atan(d.y, d.x) + t * 0.25) / 6.2832 * 6.0) - 0.5);
		float k = sin(r * 0.30 - t * 1.6 + 3.0 * an) + sin(an * 9.0 + r * 0.12 + t);
		c = hue(floor(k * 2.0) * 0.12 + sd + t * 0.03) * (0.35 + 0.65 * step(0.0, k)) * step(r, 33.0);
		c = mix(c, vec3(1.0, 0.98, 0.9), step(abs(k), 0.10) * step(r, 33.0));
	} else if (g == 4) {                                // a fish with a lamp, and a cave
		float x = p.x + t * 14.0;
		float lo = 12.0 + 7.0 * sin(x * 0.09) + 4.0 * sin(x * 0.23), hi = 62.0 + 6.0 * sin(x * 0.07 + 2.0) - 3.0 * sin(x * 0.31);
		c = mix(vec3(0.0, 0.06, 0.16), vec3(0.0, 0.28, 0.42), p.y / 72.0);
		if (p.y < lo || p.y > hi) c = mod(floor(x / 3.0) + floor(p.y / 3.0), 2.0) < 1.0 ? vec3(0.32, 0.12, 0.38) : vec3(0.24, 0.08, 0.32);
		if (mod(x, 23.0) < 3.0 && abs(p.y - lo - 9.0 - 4.0 * sin(floor(x / 23.0) * 3.0)) < 2.0) c = vec3(1.0, 0.85, 0.2);
		vec2 f = p - floor(vec2(20.0, 36.0 + 9.0 * sin(t * 1.4)));
		if (length(f * vec2(0.7, 1.0)) < 5.0) c = vec3(1.0, 0.45, 0.15);
		if (f.x < -6.0 && f.x > -11.0 && abs(f.y) < -f.x - 5.0) c = vec3(1.0, 0.6, 0.2);
		if (length(f - vec2(3.0, 1.5)) < 1.5) c = vec3(1.0);
		c += vec3(1.0, 1.0, 0.6) * step(abs(f.y + 1.0), f.x * 0.35 - 2.5) * step(f.x, 34.0) * 0.18;
	} else if (g == 5) {                                // reels
		float col_ = floor(p.x / 21.4), rx = mod(p.x, 21.4) - 10.7;
		float sp = max(0.0, 1.6 - mod(t + col_ * 0.0, 6.0) + col_ * 0.5);
		float yy = p.y / 24.0 + floor(t / 6.0) * 5.0 + (sp > 0.0 ? t * 5.0 : 0.0) + col_ * 3.0;
		float id = ihash(vec2(floor(yy), col_)), ry = (fract(yy) - 0.5) * 24.0;
		c = vec3(0.96, 0.92, 0.80) * (0.55 + 0.45 * sin(p.y / 72.0 * 3.14));
		float sh = id < 0.33 ? length(vec2(rx, ry)) - 7.0 : id < 0.66 ? abs(rx) + abs(ry) - 9.0 : max(abs(rx) - 7.0, abs(ry) - 5.0);
		if (sh < 0.0) c = hue(id * 1.7);
		if (abs(rx) > 9.7) c = vec3(0.25, 0.02, 0.05);
		if (abs(p.y - 36.0) < 1.0) c = vec3(1.0, 0.1, 0.1);
	} else if (g == 6) {                                // two old radiators, who play ball
		c = mix(vec3(0.35, 0.05, 0.30), vec3(0.08, 0.02, 0.20), p.y / 72.0);
		if (p.y < 16.0) c = mod(floor(p.x / 8.0) + floor(p.y / 5.0), 2.0) < 1.0 ? vec3(0.20, 0.45, 0.50) : vec3(0.14, 0.34, 0.42);
		float u = fract(t * 0.45), go = abs(u * 2.0 - 1.0), v = fract(u * 2.0);
		for (int i = 0; i < 2; i++) {
			float s = i == 0 ? 1.0 : -1.0;
			vec2 r = p - vec2(32.0 - s * 20.0, 14.0 + 3.0 * abs(sin(st * 3.0 + float(i) * 1.5)));
			r.x *= s;
			vec3 k = i == 0 ? vec3(0.90, 0.88, 0.80) : vec3(0.55, 0.85, 0.72);
			if (bx(r, vec2(-9.0, 4.0), vec2(8.0, 26.0)) > 0.5) c = k * (mod(r.x + 9.0, 4.0) < 1.0 ? 0.45 : 1.0);
			if (bx(r, vec2(-8.0, 0.0), vec2(-5.0, 4.0)) > 0.5 || bx(r, vec2(4.0, 0.0), vec2(7.0, 4.0)) > 0.5) c = k * 0.5;
			if (length(r - vec2(1.0, 20.0)) < 2.0 || length(r - vec2(5.0, 20.0)) < 2.0) c = vec3(0.05);
			if (bx(r, vec2(0.0, 13.0), vec2(6.0, 15.0)) > 0.5) c = vec3(0.85, 0.25, 0.25);
		}
		vec2 b = p - vec2(mix(18.0, 46.0, go), 30.0 + 26.0 * v * (1.0 - v) * 4.0 * 0.8);
		if (length(b) < 5.0) c = b.x * b.y > 0.0 ? vec3(1.0, 0.85, 0.2) : vec3(0.95, 0.3, 0.3);
	} else {                                            // a waiter on one wheel, and far too many plates
		c = mix(vec3(0.28, 0.12, 0.06), vec3(0.10, 0.04, 0.12), p.y / 72.0);
		if (p.y < 8.0) c = mod(floor((p.x + t * 9.0) / 8.0), 2.0) < 1.0 ? vec3(0.85, 0.78, 0.65) : vec3(0.30, 0.10, 0.12);
		float sway = sin(st * 1.7), wx_ = 32.0 + 8.0 * sin(st * 0.8);
		vec2 m = p - vec2(wx_, 8.0);
		float wr_ = length(m - vec2(0.0, 6.0));
		if (abs(wr_ - 5.0) < 1.0 || (wr_ < 5.0 && abs(fract((atan(m.y - 6.0, m.x) + t * 3.0) * 0.955) - 0.5) < 0.12)) c = vec3(0.80, 0.80, 0.85);
		if (bx(m, vec2(-4.0, 12.0), vec2(4.0, 24.0)) > 0.5) c = abs(m.x) < 1.5 ? vec3(0.95) : vec3(0.12, 0.16, 0.38);
		if (length(m - vec2(0.0, 28.0)) < 4.0) c = vec3(0.98, 0.75, 0.55);
		if (bx(m, vec2(-3.0, 26.0), vec2(3.0, 27.0)) > 0.5) c = vec3(0.25, 0.10, 0.05);
		if (bx(m, vec2(4.0, 21.0), vec2(12.0, 23.0)) > 0.5) c = vec3(0.12, 0.16, 0.38);
		if (bx(m, vec2(10.0, 22.0), vec2(12.0, 30.0)) > 0.5) c = vec3(0.98, 0.75, 0.55);
		float n_ = floor((m.y - 30.0) / 3.0);
		if (n_ >= 0.0 && n_ < 10.0) { float x = m.x - 11.0 - sway * n_ * n_ * 0.09; float yy = mod(m.y - 30.0, 3.0); if (abs(x) < 4.0 + yy * 1.2) c = yy < 1.0 ? vec3(0.45, 0.55, 0.70) : mod(n_, 3.0) < 1.0 ? vec3(0.95, 0.45, 0.40) : vec3(0.96, 0.96, 0.92); }
	}
	return c;
}
void fragment() {
	int g = int(inst.x * 7.999);
	float sd = inst.y;
	vec3 a = hue(inst.z), b_ = hue(inst.z + 0.45);
	vec3 n = normalize(wn);
	// dead, then a bar of colours, then on again
	float back = 0.9 + sd * 1.5;
	float dead = step(0.10, boom_) * step(boom_, back), boot = step(back, boom_) * step(boom_, back + 0.55), zap = step(boom_, 0.10);
	float power = 1.0 - dead;
	float far = smoothstep(-6.0, -46.0, wp.z);
	vec3 room = vec3(1.0, 0.15, 0.55) * max(dot(n, normalize(vec3(-sign(wp.x) * 0.7, 0.5, -0.3))), 0.0) * 0.10 + vec3(0.10, 0.45, 1.0) * max(dot(n, normalize(vec3(0.1, 0.9, 0.5))), 0.0) * 0.10;
	vec3 skin = vec3(0.030, 0.022, 0.045);
	vec3 c = skin + room;
	float jack = drive * step(0.5, fract(clock * 2.0 + sd * 3.0));
	vec3 rb = hue(clock * 0.35 + sd + q.y * 0.4);
	if (part == 3.0) {
		vec2 p = vec2(q.x, q.y);
		vec2 e = abs(p - 0.5) * 2.0;
		float tube = smoothstep(1.0, 0.94, max(e.x, e.y));
		vec2 pp = floor(p * vec2(64.0, 72.0));
		vec3 s = game(g, pp, clock * 0.85 + sd * 50.0, sd);
		s = mix(s, s.brg * 1.2 + 0.05, step(0.5, drive) * step(0.5, fract(pp.y / 24.0 - clock * 1.5)));                            // (jackpot: its colours roll)
		if (danger > 0.5) s = mix(s, vec3(1.0, 0.06, 0.04), step(0.86, max(e.x, e.y)) * step(0.5, fract(clock * 2.6 + sd)) * 0.9);
		s = mix(s, vec3(1.0) - s, step(0.4, win) * step(0.5, fract(clock * 9.0)));
		vec3 bars = hue(floor(p.x * 7.0) / 7.0) * 0.85;
		s = mix(s, bars, boot);
		float line = smoothstep(0.02, 0.0, abs(p.y - 0.5)) * smoothstep(0.5, 0.0, abs(p.x - 0.5) + (boom_ - 0.1) * 0.9);
		s = mix(s, vec3(line), dead);
		s = mix(s, vec3(ihash(pp + floor(clock * 60.0))) * 1.2, zap);
		s *= 0.82 + 0.18 * step(0.5, fract(p.y * 72.0));
		s *= 1.0 - 0.30 * dot(e * e, e * e) * 0.5;
		c = mix(vec3(0.010), pow(s, vec3(1.25)) * 1.45 + 0.012, tube);
		c += vec3(0.7, 0.8, 1.0) * 0.05 * smoothstep(0.02, 0.0, abs(p.x + p.y * 0.5 - 0.45) - 0.05);
	} else if (part == 5.0) {                               // the sign on top: a mark of its own, no letters
		vec2 p = (q - 0.5) * vec2(4.6, 1.5);
		float on_ = power * (0.9 + 0.1 * sin(clock * 50.0 + sd * 9.0)) * (1.0 - 0.7 * step(0.97, ihash(vec2(floor(clock * 14.0), sd * 91.0))));
		c = mix(a * 0.80, b_ * 0.62, smoothstep(-0.7, 0.7, p.y + 0.3 * sin(p.x * 2.0 + sd * 9.0)));
		c = mix(c, rb, drive);
		float ray = step(0.5, fract(atan(p.y, p.x) * 2.55 + clock * 0.3));
		c = mix(c, c * 1.5 + 0.08, ray * 0.6);
		float r = length(p), k = fract(sd * 13.0), an = atan(p.x, p.y);
		float m = k < 0.25 ? r - 0.38 - 0.20 * abs(cos(an * 2.5)) : k < 0.5 ? min(r - 0.36, abs(length(p * vec2(0.45, 1.9)) - 0.46) - 0.09) : k < 0.75 ? max(abs(p.x * 0.5 + (p.y > 0.0 ? 0.12 : -0.12) - p.y * 0.35) - 0.17, abs(p.y) - 0.55) : abs(abs(p.x) - 0.45) + abs(p.y) - 0.36;
		c = mix(c, vec3(1.0, 0.97, 0.86), smoothstep(0.04, -0.04, m));
		c = mix(c, vec3(0.04, 0.0, 0.08), smoothstep(0.05, 0.02, abs(m - 0.06)) * 0.85);
		vec2 e = abs(q - 0.5) * 2.0;
		c *= (0.95 + 0.35 * beat * (0.4 + heat * 0.3)) * on_ + 0.03;
		c = mix(c, vec3(0.05), smoothstep(0.93, 0.97, max(e.x, e.y * 0.98)));
		c *= 1.0 + 0.7 * win;
	} else if (part == 2.0) {                               // the panel: paint, and the screen's light on it
		c = mix(a * 0.22, b_ * 0.18, step(0.5, fract(q.x * 3.0 + q.y * 1.5 + sd * 3.0)));
		c += (a * 0.5 + 0.25) * 0.30 * smoothstep(0.2, 1.0, q.y) * power;
	} else if (part == 0.0) {                               // the coin door
		c = mix(c, a * 0.10 + skin, 0.6);
		vec2 p = abs(q - vec2(0.5, 0.56)) ;
		float d = max(p.x - 0.22, p.y - 0.30);
		c = mix(c, vec3(0.055, 0.055, 0.065) * (1.0 + 0.6 * q.y), smoothstep(0.01, -0.01, d));
		c += vec3(0.30, 0.28, 0.34) * smoothstep(0.012, 0.0, abs(d));
		vec2 s = vec2(abs(q.x - 0.5) - 0.095, q.y - 0.66);
		vec3 lamp = mix(vec3(1.0, 0.18, 0.05), vec3(0.2, 1.0, 0.4), step(0.5, drive)) * (0.55 + 0.45 * step(0.5, fract(clock * 1.2 + sd))) * power;
		c = mix(c, lamp * 1.25, step(max(abs(s.x) - 0.045, abs(s.y) - 0.07), 0.0));
		c = mix(c, vec3(0.02), step(max(abs(s.x) - 0.010, abs(s.y) - 0.045), 0.0));
		c += lamp * 0.12 * exp(-dot(s, s) * 40.0);
	} else if (part == 9.0) {                               // its side: broad stripes, a glowing edge
		float w = q.y * 3.0 + q.x * 2.0 + 0.4 * sin(q.x * 5.0 + sd * 20.0);
		float k = fract(w * 0.8 + sd);
		c = k < 0.33 ? a * 0.30 : k < 0.5 ? b_ * 0.34 : k < 0.58 ? vec3(0.42, 0.38, 0.30) : skin * 1.4;
		c = c * (0.55 + 0.6 * q.y) + room * 1.5;
	} else if (part == 10.0) c = vec3(0.35, 0.34, 0.40) * (0.4 + 0.6 * n.y);
	else if (part == 11.0) c = mix(vec3(1.0, 0.08, 0.10), b_, step(0.5, sd)) * (0.35 + 0.75 * max(n.y, 0.0)) + pow(max(n.y, 0.0), 12.0) * 0.4;
	else if (part == 12.0) c = hue(floor(q.x * 5.0) * 0.21 + sd) * (0.55 + 0.45 * n.y) * (0.55 + 0.75 * step(0.5, fract(clock * 1.7 + floor(q.x * 5.0) * 0.31 + sd)) * power);
	else if (part == 13.0) c = mix(a, rb, drive) * (0.55 + 0.45 * beat * (0.4 + 0.3 * heat)) * power * 1.1 + 0.02;                        // the strip of light down its edges
	c *= 1.0 + 0.35 * jack * step(part, 9.5);
	c = mix(c, vec3(0.05, 0.010, 0.09), far * 0.45);
	ALBEDO = shown(c);
}
