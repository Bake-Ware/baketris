shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "sub.gdshaderinc"
uniform vec2 look = vec2(0.0);    // where the piece is, from the big port
varying vec2 wp;
// What passes outside: jellies, a string of lights as long as the boat, a fish that brings its own lamp, a whale; in OVERDRIVE a serpent with
// lights down its side; and after a blast somebody has a look who made that noise. In the plane at z -16, seen only through the ports.
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy; }
void jelly(inout vec3 c, vec2 p, float z, vec3 h, float s) {
	float pu = 0.5 + 0.5 * sin(clock * 2.2 + s * 9.0);
	vec2 l = (p - vec2(0.0, 0.25 * pu * z)) / z;
	if (abs(l.x) > 2.0 || l.y > 1.8 || l.y < -4.0) return;
	float w = 0.86 + 0.20 * pu;
	float d = max(length(l * vec2(1.0 / w, 1.0 + 0.15 * pu)) - 1.0, -0.12 - l.y + 0.06 * cos(l.x * 12.0));
	c += h * exp(-max(d, 0.0) * 3.0) * 0.16;
	float tn = 0.0;
	for (int i = -3; i <= 3; i++) {
		float fi = float(i);
		tn = max(tn, smoothstep(0.045, 0.010, abs(l.x - fi * w * 0.26 - (0.10 * sin(l.y * 2.3 + clock * 1.7 + fi) + 0.05 * sin(l.y * 5.0 + clock * 2.6 + fi * 2.0)) * smoothstep(0.0, -1.5, l.y))) * (abs(fi) < 1.5 ? 1.0 : 0.55));
	}
	c += h * tn * step(l.y, -0.05) * smoothstep(-3.6, -0.4, l.y) * 0.55;
	float rib = 0.75 + 0.25 * cos(atan(l.x, l.y + 0.6) * 22.0);
	vec3 b = h * (0.18 + 0.75 * smoothstep(-0.30, 0.02, d)) * rib + mix(h, vec3(1.0), 0.5) * smoothstep(0.10, 0.0, abs(l.y + 0.10)) * 0.8;
	b = b * 1.25 + mix(h, vec3(1.0), 0.6) * smoothstep(0.34, 0.12, length((l - vec2(0.0, 0.28)) * vec2(1.0, 1.4)) * (1.0 + 0.3 * sin(atan(l.y - 0.28, l.x) * 4.0))) * 0.7;
	c = mix(c, c * 0.35 + b, smoothstep(0.03, -0.03, d) * 0.85);
}
void fragment() {
	vec2 p = wp;
	float deepk = smoothstep(-12.0, 34.0, p.y);
	vec3 c = mix(vec3(0.0005, 0.004, 0.014), vec3(0.002, 0.036, 0.085), deepk);
	float cur = vnoise(p * vec2(0.09, 0.16) + vec2(clock * 0.05, 0.0)) * 0.6 + vnoise(p * vec2(0.22, 0.31) - vec2(clock * 0.07, 3.0)) * 0.4;
	c *= 0.45 + 1.1 * cur;
	vec3 party = sb_hue(clock * 0.07 + p.x * 0.012 + p.y * 0.02);
	c += party * drive_ * 0.08 * cur;
	// a whale, far off
	float wx = mod(clock * 1.3 + 40.0, 170.0) - 85.0;
	vec2 w = vec2(p.x - wx, p.y - 10.0 - 1.5 * sin(wx * 0.05)) / 13.0;
	if (abs(w.x) < 1.3 && abs(w.y) < 0.6) {
		w.y += 0.05 * sin(w.x * 3.0 - clock * 0.9) * smoothstep(0.3, -1.0, w.x);
		float t = clamp((w.x + 1.0) * 0.5, 0.0, 1.0);
		float th = 0.27 * pow(max(sin(3.14159 * pow(t, 0.62)), 0.0), 0.8) + 0.012;
		float d = abs(w.y) - th;
		d = max(d, abs(w.x) - 1.0);
		vec2 f = w - vec2(-1.02, 0.0);
		d = min(d, max(abs(f.y) - 0.20 + 0.0 * f.x, abs(f.x + 0.10 - 0.55 * abs(f.y)) - 0.045));                 // the flukes, edge on
		vec2 g = w - vec2(0.42, -0.24);
		d = min(d, length(vec2(g.x * 0.8 + g.y * 0.9, g.y * 0.55 - g.x * 0.25) * vec2(1.0, 2.2)) - 0.10);
		float body = smoothstep(0.02, -0.03, d);
		vec3 wc = mix(vec3(0.003, 0.016, 0.028), vec3(0.030, 0.13, 0.18), smoothstep(-0.05, 0.28, w.y)) * (0.8 + 0.4 * vnoise(w * 14.0));
		float gr = smoothstep(0.35, 0.5, abs(fract(w.y * 26.0 + w.x * 1.5) - 0.5)) * step(w.y, -0.03) * step(0.0, w.x);
		wc *= 1.0 - 0.45 * gr;
		vec2 sg = w * vec2(9.0, 11.0), sf = fract(sg) - 0.5;
		float sh = hash21(floor(sg) + 90.0);
		wc += mix(vec3(0.25, 0.9, 1.0), party, drive_) * smoothstep(0.16, 0.04, length(sf)) * step(0.62, sh) * (0.35 + 1.2 * drive_) * (0.5 + 0.5 * sin(w.x * 9.0 - clock * 2.5 + sh * 3.0));
		wc += vec3(0.9, 0.95, 1.0) * smoothstep(0.018, 0.008, length(w - vec2(0.66, 0.015))) * 0.6;
		c = mix(c, wc, body * 0.9);
	}
	// what snows down there
	for (int i = 0; i < 2; i++) {
		float fi = float(i), z = 1.5 + fi * 1.2;
		vec2 g = p / z + vec2(0.05 * sin(clock * 0.4 + fi), clock * (0.12 + 0.05 * fi)) + fi * 7.3, id = floor(g);
		float h = hash21(id + 60.0);
		vec2 o = fract(g) - 0.5 - (vec2(h, fract(h * 31.0)) - 0.5) * 0.7;
		float m = smoothstep(0.07 + 0.05 * fract(h * 13.0), 0.0, length(o)) * step(0.35, h);
		c += mix(vec3(0.20, 0.42, 0.46) * 0.5, sb_hue(h * 3.0 + clock * 0.1) * 1.6, drive_) * m;
	}
	// the long one: a string of lights with what hangs off it
	float sx = p.x + clock * 1.5, yb = -0.4 + 1.1 * sin(sx * 0.21 + clock * 0.13) + 0.4 * sin(sx * 0.55 + clock * 0.4);
	float dy = p.y - yb;
	if (abs(dy) < 5.0) {
		float bx = fract(sx * 0.9), bi = floor(sx * 0.9), pls = 0.35 + 0.65 * pow(0.5001 + 0.5 * sin(bi * 0.55 - clock * 3.4), 3.0);
		vec3 h = mix(vec3(1.0, 0.24, 0.50), vec3(0.30, 0.65, 1.0), 0.5 + 0.5 * sin(bi * 0.2));
		c += h * exp(-abs(dy) * 1.5) * 0.10;
		c += h * smoothstep(0.07, 0.0, abs(dy)) * 0.5;
		c += mix(h, vec3(1.0), 0.45) * smoothstep(0.24, 0.10, length(vec2((bx - 0.5) / 0.9, dy))) * pls * 1.1;
		float th = abs((bx - 0.5) / 0.9 - 0.12 * sin(dy * 2.4 + clock * 2.0 + bi));
		c += h * smoothstep(0.05, 0.0, th) * step(dy, 0.0) * smoothstep(-4.2 * fract(bi * 0.618), -0.2, dy) * 0.40 * pls;
	}
	jelly(c, p - vec2(-23.6 + 2.0 * sin(clock * 0.11), 11.6 + 2.0 * sin(clock * 0.17 + 1.0)), 1.9, vec3(0.20, 0.85, 1.0), 0.1);
	jelly(c, p - vec2(-26.6 + 1.6 * sin(clock * 0.13 + 2.0), 8.2 + 1.8 * sin(clock * 0.15)), 0.95, vec3(1.0, 0.35, 0.75), 0.5);
	jelly(c, p - vec2(1.0 + 2.5 * sin(clock * 0.12 + 4.0), 15.0 + 1.5 * sin(clock * 0.19)), 1.5, vec3(0.70, 0.45, 1.0), 0.8);
	jelly(c, p - vec2(11.5 + 1.5 * sin(clock * 0.14 + 1.0), 0.8 + 1.2 * sin(clock * 0.2 + 2.0)), 0.8, vec3(0.35, 1.0, 0.60), 0.3);
	// the angler: its lamp first, then teeth
	float ax = -23.4 + 15.0 * sin(clock * 0.12 + 1.2), dr = cos(clock * 0.12 + 1.2) >= 0.0 ? 1.0 : -1.0;
	vec2 a = (p - vec2(ax, 7.4 + 0.8 * sin(clock * 0.31))) * vec2(dr, 1.0);
	vec2 lu = vec2(2.7 + 0.15 * sin(clock * 1.9), 1.55 + 0.25 * sin(clock * 1.3));
	float ld = length(a - lu);
	if (ld < 9.0) {
		float lamp = (0.75 + 0.25 * sin(clock * 5.0) * sin(clock * 3.1)) * (1.0 + drive_);
		vec2 b = a * vec2(0.80, 1.0);
		b.y += 0.10 * sin(a.x * 1.4 - clock * 3.0) * smoothstep(0.0, -2.5, a.x);
		float d = length(b * vec2(1.0, 1.1)) - 1.35;
		d = min(d, max(abs(b.y) - 0.25 - 0.38 * max(-b.x - 1.5, 0.0), abs(b.x + 1.9) - 0.75));                      // tail
		d = min(d, max(abs(b.x + 0.2 + 0.4 * (b.y - 1.2)) - 0.42, abs(b.y - 1.35) - 0.42 + 0.1 * sin(b.x * 14.0)));      // back fin
		float mo = max(abs(b.y + 0.22 - 0.30 * (b.x - 0.5)) - 0.36 * smoothstep(0.1, 1.2, b.x), 0.15 - b.x);          // its mouth
		d = max(d, -mo);
		vec3 fc = vec3(0.012, 0.020, 0.026) * (0.7 + 0.7 * vnoise(b * 5.0)) + vec3(0.75, 0.62, 0.25) * lamp * 0.30 / (0.6 + ld * ld) * (0.6 + 0.8 * vnoise(b * 7.0 + 3.0));
		c = mix(c, fc, smoothstep(0.05, -0.02, d));
		float te = abs(fract(b.x * 5.5) - 0.5) * 0.55;
		float up = b.y + 0.22 - 0.30 * (b.x - 0.5);
		float tooth = max(step(0.36 * smoothstep(0.1, 1.2, b.x) - te, up) , step(up, -0.36 * smoothstep(0.1, 1.2, b.x) + te * 0.9)) * step(mo, 0.0) * step(length(b * vec2(1.0, 1.1)), 1.37);
		c = mix(c, vec3(0.80, 0.78, 0.60) * (0.10 + lamp * 0.9 / (0.6 + ld * 0.8)), tooth);
		float ey = length(b - vec2(0.55, 0.62));
		c = mix(c, vec3(0.55, 0.85, 0.70) * 0.8, smoothstep(0.21, 0.17, ey));
		c = mix(c, vec3(0.0), smoothstep(0.10, 0.07, length(b - vec2(0.60, 0.61))));
		float st = abs(a.y - mix(1.2, lu.y, smoothstep(0.2, lu.x, a.x)) - 0.75 * sin(clamp((a.x - 0.2) / (lu.x - 0.2), 0.0, 1.0) * 3.14)) ;
		c = mix(c, vec3(0.05, 0.06, 0.05), smoothstep(0.07, 0.03, st) * step(0.2, a.x) * step(a.x, lu.x));
		c += vec3(1.0, 0.85, 0.35) * lamp * (smoothstep(0.26, 0.12, ld) * 1.4 + 0.30 * exp(-ld * 1.1));
	}
	// OVERDRIVE: the serpent
	if (drive_ > 0.01) {
		float sp = p.x + clock * 9.0, yc = 9.5 + 4.6 * sin(p.x * 0.17 + clock * 1.5), sl = 4.6 * 0.17 * cos(p.x * 0.17 + clock * 1.5);
		float d = (p.y - yc) / sqrt(1.0 + sl * sl), th = 2.0;
		float bd = smoothstep(0.08, -0.08, abs(d) - th);
		vec3 sc = vec3(0.004, 0.03, 0.05) + party * 0.10 * sqrt(max(1.0 - d * d / (th * th), 0.0));
		vec2 sg = vec2(sp * 1.7, d * 2.6 + 0.5 * mod(floor(sp * 1.7), 2.0));
		float rd = sqrt(max(1.0 - d * d / (th * th), 0.0)), so = length(fract(sg) - vec2(0.25, 0.5));
		sc += party * (smoothstep(0.30, 0.52, so) * smoothstep(0.62, 0.52, so) * 0.34 + 0.06) * rd * (0.4 + 0.6 * smoothstep(-2.0, 2.0, d));
		sc += mix(party, vec3(1.0), 0.4) * smoothstep(0.30, 0.10, length(vec2((fract(sp * 0.45) - 0.5) / 0.45 * 0.6, d - 0.2))) * (0.7 + 0.9 * beat);
		sc += party * smoothstep(0.16, 0.0, abs(d + 1.1)) * 1.0;
		float fin = step(th, d) * smoothstep(1.7, 0.2, d - th + 0.5 * abs(fract(sp * 0.5) - 0.5)) * (0.4 + 0.6 * step(0.35, fract(sp * 2.0)));
		c = mix(c, sc, bd * drive_);
		c += party * fin * 0.55 * drive_;
	}
	// who was that
	if (boom_ > 0.5 && boom_ < 5.0) {
		vec2 e = p - vec2(-23.4, 10.5);
		float r = length(e);
		if (r < 9.0) {
			float open = smoothstep(0.7, 1.05, boom_) * smoothstep(4.6, 4.2, boom_) * (1.0 - 0.9 * smoothstep(0.10, 0.0, abs(boom_ - 2.5)));
			float lid = abs(e.y) - open * 5.0 * sqrt(max(1.0 - e.x * e.x / 60.0, 0.0));
			vec2 i = e - look * 1.5;
			float ri = length(i), an = atan(i.y, i.x);
			vec3 k = vec3(0.10, 0.07, 0.05) * (1.0 - r * 0.07);
			vec3 iris = mix(vec3(1.0, 0.62, 0.08), vec3(0.25, 0.85, 0.35), smoothstep(1.2, 3.6, ri)) * (0.35 + 0.75 * vnoise(vec2(an * 9.0, ri * 0.7))) * 1.3;
			k = mix(k, iris, smoothstep(3.75, 3.6, ri));
			k *= 1.0 - 0.8 * smoothstep(0.5, 0.0, abs(ri - 3.75));
			float pup = length(i * vec2(1.0 / (0.75 + 0.3 * sin(clock * 1.7)), 0.36)) - 1.0;
			k = mix(k, vec3(0.0), smoothstep(0.08, -0.04, pup));
			k += vec3(0.7, 0.95, 1.0) * smoothstep(0.7, 0.4, length(i - vec2(-1.3, 1.7))) * 0.9;
			vec3 skin = vec3(0.012, 0.045, 0.050) * (0.5 + 1.2 * vnoise(e * 1.3) + 0.6 * vnoise(e * 4.0)) * (1.0 + 1.5 * smoothstep(0.7, 0.0, abs(lid)));
			vec3 all = mix(k, skin, smoothstep(-0.08, 0.08, lid));
			c = mix(c, all, smoothstep(0.45, 0.8, boom_) * smoothstep(5.0, 4.6, boom_));
		}
	}
	if (boom_ < 2.4) {                                           // and all the air that got out
		vec2 g = vec2(p.x * 0.8, p.y * 0.8 - boom_ * 13.0), id = floor(g);
		float h = hash21(id + 200.0), r = 0.15 + 0.3 * h, d = length(fract(g) - 0.5 - (vec2(h, fract(h * 17.0)) - 0.5) * 0.3) - r;
		float on_ = step(0.35, fract(h * 7.0)) * smoothstep(2.4, 1.4, boom_) * smoothstep(-2.0, 4.0, boom_ * 26.0 - p.y - 4.0);
		c += vec3(0.4, 0.8, 0.95) * (smoothstep(0.06, 0.0, abs(d)) + 0.12 * step(d, 0.0)) * on_;
	}
	ALBEDO = shown(max(c, 0.0));
}
