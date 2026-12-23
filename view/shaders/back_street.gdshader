shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// A wall in an alley at night that everybody has painted on: a squid with a can in every arm (its eyes follow the piece, its arms move), a word nobody
// knows in letters as tall as a man, tags, stencils, a lamp with moths, wet ground. A blast throws paint at it; in OVERDRIVE the light goes ultraviolet.
global uniform vec4 piece_at;
uniform float boom_t = 99.0;
uniform float boom_n = 0.0;
uniform float drive = 0.0;
float bx(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float sg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
vec2 ro(vec2 p, float a) { return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)); }
float speck(vec2 p, float s) { return ihash(floor(p * s)); }
void lay(inout vec3 c, inout float lit, vec3 k, float d, float px, float o) { float m = smoothstep(px, -px, d) * o; c = mix(c, k, m); lit = mix(lit, 1.0, m); }
void lay0(inout vec3 c, vec3 k, float d, float px, float o) { c = mix(c, k, smoothstep(px, -px, d) * o); }
float can(vec2 q) { return min(bx(q, vec2(0.42, 0.85), 0.12), bx(q - vec2(0.0, 1.02), vec2(0.17, 0.2), 0.06)); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);
	if (boom_t < 1.4) p += vec2(sin(boom_t * 61.0), cos(boom_t * 53.0)) * 0.10 * exp(-boom_t * 3.5);
	float px = fwidth(p.x) * 1.1, lit = 0.0;
	const float G = 0.9;                                            // where the ground begins
	vec2 w = p; float wet = 0.0;
	if (p.y < G) {                                                  // the wall again, in the wet
		wet = 1.0;
		w = vec2(p.x + (vnoise(p * vec2(1.2, 7.0) + vec2(0.0, clock * 0.4)) - 0.5) * 0.9 * (0.4 + G - p.y) * 0.5, G + (G - p.y) * 1.9);
	}
	// bricks
	vec2 q = w * vec2(0.62, 1.72); q.x += 0.5 * mod(floor(q.y), 2.0);
	vec2 i = floor(q), f = q - i;
	float h = ihash(i), m = max(abs(f.x - 0.5) * 2.0 - 0.90, abs(f.y - 0.5) * 2.0 - 0.78);
	float joint = smoothstep(-0.03, 0.10, m + 0.06 * (vnoise(w * 6.0) - 0.5));
	vec3 wall = mix(vec3(0.105, 0.052, 0.058), vec3(0.165, 0.080, 0.070), h) * (0.75 + 0.5 * vnoise(w * 5.0));
	wall = mix(wall, vec3(0.045, 0.040, 0.050), joint);
	float rel = 1.0 - 0.45 * joint + 0.25 * smoothstep(0.62, 0.86, f.y) * (1.0 - joint) - 0.25 * smoothstep(0.30, 0.12, f.y) * (1.0 - joint);      // paint lies on it, the bricks still show
	vec3 c = vec3(1.0);
	c = wall;
	float pa = 0.0;                                                 // where paint is
	// older layers: big soft fields, half gone
	float o1 = smoothstep(0.02, -0.02, abs(w.y - 5.6 - 0.8 * sin(w.x * 0.3)) - 2.7 + 0.5 * vnoise(w * 1.7)) * step(0.36, vnoise(w * vec2(2.0, 1.0) + 9.0));
	lay(c, pa, mix(vec3(0.055, 0.115, 0.22), vec3(0.16, 0.07, 0.25), smoothstep(-14.0, 14.0, w.x)) * 1.4, -o1 + 0.5, 0.3, 0.75);
	// tags: quick loops of a fat pen, that nobody can read
	for (int k = 0; k < 3; k++) {
		float y0 = k == 0 ? 19.6 : (k == 1 ? 3.7 : 7.2), x0 = float(k) * 31.7;
		float u = w.x * 1.25 + x0, t = u + 0.55 * sin(u * 2.3) + 0.35 * sin(u * 5.1);
		float yy = 0.62 * sin(t * 2.0) * (0.6 + 0.6 * vnoise(vec2(u * 0.6, 3.0))) + 0.25 * sin(t * 4.7);
		float gate = step(0.42, vnoise(vec2(floor(u * 0.22) * 3.1, float(k) + 2.0)));
		float d = abs(w.y - y0 - yy) / sqrt(1.0 + 3.0 * pow(cos(t * 2.0), 2.0)) - 0.075;
		lay(c, pa, k == 0 ? vec3(0.80, 0.80, 0.86) : (k == 1 ? vec3(0.95, 0.78, 0.10) : vec3(0.05, 0.75, 0.62)), d, px, gate * 0.80);
	}
	vec3 ink = vec3(0.010, 0.008, 0.020), white = vec3(0.95, 0.94, 0.90);
	// the squid
	vec2 s = w - vec2(-14.7, 13.4);
	if (abs(s.x) < 6.2) {
		float t = clock * 0.8 + heat_t * 0.55, arm = 9.0, ak = 0.0;
		for (int k = 0; k < 6; k++) {
			float fk = float(k) - 2.5, y = -s.y - 1.0;               // 0 at its skirt
			if (y > 0.0 && y < 10.5) {
				float x = fk * (0.72 + 0.10 * y) + (0.30 + 0.09 * y) * sin(y * 0.85 - t * 1.3 + fk * 1.9);
				float r = mix(0.62, 0.14, y / 10.5), d = abs(s.x - x) / sqrt(1.0 + pow(0.35 * cos(y * 0.85 - t * 1.3 + fk * 1.9), 2.0)) - r;
				if (d < arm) { arm = d; ak = fract(y * 1.35) - 0.5; }
			}
		}
		float cap = length(vec2(s.x, (s.y - 1.4) * (s.y > 1.4 ? 0.72 : 1.05))) - 3.0;
		float fin = max(abs(s.x) - 3.9 + abs(s.y - 4.0) * 1.2, -s.y + 2.5);
		float body = min(min(cap, fin), arm);
		float ha = smoothstep(1.3, 0.1, body);
		c = mix(c, vec3(0.20, 0.95, 0.90) * 0.75, step(speck(w, 9.0), ha * ha * 0.85) * step(0.0, body) * 0.75); pa = max(pa, ha * ha);
		lay(c, pa, ink, body - 0.17, px, 1.0);
		vec3 sk = mix(vec3(0.90, 0.05, 0.34), vec3(1.0, 0.45, 0.10), smoothstep(-3.0, 4.5, s.y + (speck(w, 11.0) - 0.5) * 2.6));
		sk = mix(sk, vec3(0.42, 0.02, 0.32), smoothstep(-0.05, 0.9, s.x * 0.34 - s.y * 0.05 + (speck(w + 5.0, 11.0) - 0.5) * 0.5) * step(cap, 0.0) * 0.8);
		if (arm < min(cap, fin)) { sk = mix(vec3(0.95, 0.10, 0.36), vec3(0.45, 0.04, 0.42), smoothstep(0.0, 9.0, -s.y)); sk = mix(sk, vec3(1.0, 0.66, 0.55), smoothstep(0.17 + px, 0.17, length(vec2(ak / 1.35, arm + 0.30)))); }
		lay(c, pa, sk, body, px, 1.0);
		lay(c, pa, white, max(abs(cap + 0.42) - 0.10, max(s.x + 0.4, 1.9 - s.y)), px, 1.0);
		// its eyes
		vec2 look = clamp(vec2(piece_at.x + 14.7, piece_at.y - 13.4) * 0.05, vec2(-0.42), vec2(0.42));
		float sq = 1.0 - 0.75 * exp(-boom_t * 1.4) ;
		for (int k = -1; k <= 1; k += 2) {
			vec2 e = s - vec2(1.25 * float(k), 0.55); e.y /= sq;
			lay(c, pa, ink, length(e) - 1.17, px, 1.0); lay(c, pa, white, length(e) - 1.0, px, 1.0);
			lay(c, pa, vec3(0.05, 0.75, 0.80), length(e - look) - 0.60, px, 1.0); lay(c, pa, ink, length(e - look) - 0.36, px, 1.0);
			lay(c, pa, white, length(e - look - vec2(-0.2, 0.22)) - 0.14, px, 1.0);
		}
		// two cans it holds up
		for (int k = -1; k <= 1; k += 2) {
			float fk = float(k); vec2 b = ro(s - vec2(3.55 * fk, -2.6 + 0.35 * sin(t * 1.5 + fk)), 0.25 * fk + 0.10 * sin(t * 2.0 + fk));
			float d = can(b); lay(c, pa, ink, d - 0.13, px, 1.0);
			lay(c, pa, mix(vec3(0.80, 0.82, 0.88), k < 0 ? vec3(1.0, 0.80, 0.05) : vec3(0.15, 0.85, 0.35), step(abs(b.y), 0.5)) * (0.55 + 0.6 * smoothstep(0.4, -0.3, b.x)), d, px, 1.0);
		}
	}
	// the word: Z O K, one over the other
	vec2 z = w - vec2(14.6, 0.0);
	if (abs(z.x) < 5.0 && w.y > 4.5) {
		for (int k = 0; k < 3; k++) {
			float fk = float(k); vec2 l = ro(z - vec2(k == 1 ? 0.5 : -0.35, 17.0 - 4.55 * fk), k == 1 ? -0.10 : 0.12);
			l.y += 0.14 * sin(l.x * 1.6 + clock * 1.1 + heat_t * 0.7 + fk) * (0.3 + 0.5 * min(heat, 2.0));
			if (abs(l.y) > 3.3) continue;
			vec2 l2 = l - vec2(0.42, -0.42);
			float d, d2;
			if (k == 0) { d = min(min(sg(l, vec2(-1.7, 1.45), vec2(1.7, 1.45)), sg(l, vec2(1.6, 1.4), vec2(-1.6, -1.4))), sg(l, vec2(-1.7, -1.45), vec2(1.9, -1.45)));
				d2 = min(min(sg(l2, vec2(-1.7, 1.45), vec2(1.7, 1.45)), sg(l2, vec2(1.6, 1.4), vec2(-1.6, -1.4))), sg(l2, vec2(-1.7, -1.45), vec2(1.9, -1.45))); }
			else if (k == 1) { d = abs(length(l * vec2(0.86, 1.0)) - 1.42); d2 = abs(length(l2 * vec2(0.86, 1.0)) - 1.42); }
			else { d = min(sg(l, vec2(-1.5, 1.6), vec2(-1.5, -1.6)), min(sg(l, vec2(1.6, 1.6), vec2(-0.9, 0.0)), sg(l, vec2(-0.7, 0.1), vec2(1.8, -1.7))));
				d2 = min(sg(l2, vec2(-1.5, 1.6), vec2(-1.5, -1.6)), min(sg(l2, vec2(1.6, 1.6), vec2(-0.9, 0.0)), sg(l2, vec2(-0.7, 0.1), vec2(1.8, -1.7)))); }
			const float R = 0.74; d -= R; d2 -= R;
			vec3 base = k == 0 ? vec3(0.10, 0.80, 0.95) : (k == 1 ? vec3(1.0, 0.78, 0.06) : vec3(0.45, 0.90, 0.12));
			vec3 to = k == 0 ? vec3(0.30, 0.12, 0.85) : (k == 1 ? vec3(1.0, 0.22, 0.06) : vec3(0.02, 0.45, 0.50));
			float ha = smoothstep(1.5, 0.1, min(d, d2));
			c = mix(c, vec3(1.0, 0.15, 0.50) * 0.8, step(speck(w + 3.0, 9.0), ha * ha * 0.75) * 0.75); pa = max(pa, ha * ha * 0.8);
			lay(c, pa, ink, min(d2, d) - 0.18, px, 1.0);
			lay(c, pa, to * 0.40, d2, px, 1.0); lay(c, pa, ink, d - 0.14, px, 1.0);
			vec3 fi = mix(base, to, smoothstep(0.9, -1.1, l.y + (speck(w, 11.0) - 0.5) * 1.3));
			fi = mix(fi, base * 0.4 + 0.6, step(length(fract(l * 1.15 + fk * 0.3) - 0.5), 0.17 + 0.12 * sin(floor(l.x * 1.15) + floor(l.y * 1.15))) * 0.8);
			lay(c, pa, fi, d, px, 1.0);
			lay(c, pa, white, max(abs(d + 0.22) - 0.055, -(l.y - 0.35 * l.x - 0.6)), px, 1.0);
		}
		// it drips
		float dx = z.x * 2.1, di = floor(dx), dh = ihash(vec2(di, 6.0)); float len = 1.0 + 2.6 * dh;
		lay(c, pa, ink, max(abs(fract(dx) - 0.5) / 2.1 - 0.05, max(w.y - 7.2, 5.9 - len * 0.6 - w.y + 1.2)), px, step(0.45, dh) * step(abs(z.x), 2.3));
	}
	// stencils: a paper plane, an arrow, a hand of small birds
	vec2 b = ro(w - vec2(-8.6, 3.9), 0.25);
	lay(c, pa, white * 0.9, max(max(abs(b.y) - 0.55 * (1.0 - (b.x + 1.2) / 2.6) , abs(b.x) - 1.3), -(abs(b.y - 0.06) - 0.05)), px, 0.85 * step(0.25, vnoise(w * 7.0)));
	for (int k = 0; k < 3; k++) { vec2 v = w - vec2(8.3 + 1.0 * float(k), 3.6 + 0.6 * float(k) + 0.25 * float(k * k)); float wg = abs(v.y - 0.45 * abs(v.x) + 0.35 * v.x * v.x * 2.0) - 0.075; lay(c, pa, white * 0.9, max(wg, abs(v.x) - 0.5), px, 0.85); }
	// paint a blast has thrown at it, that runs
	if (boom_t < 6.0) for (int k = 0; k < 6; k++) {
		float hk = ihash(vec2(float(k), boom_n)), h2 = ihash(vec2(float(k) + 20.0, boom_n)), sd = k % 2 == 0 ? -1.0 : 1.0;
		vec2 v = w - vec2(sd * (8.5 + 9.0 * hk), 6.0 + 13.0 * h2); float R = (1.2 + 1.2 * fract(hk * 7.0)) * smoothstep(0.02 * float(k), 0.02 * float(k) + 0.12, boom_t);
		float an = atan(v.y, v.x), r = length(v);
		// a round blot with arms that shoot out of it, thin, a drop at the end of each
		vec2 u = v / max(r, 0.001); float sp = fract((an / TAU + 0.5) * 17.0), si = floor((an / TAU + 0.5) * 17.0), sh = ihash(vec2(si, hk * 60.0));
		float d = r - R * (0.46 + 0.16 * vnoise(u * 2.6 + hk * 40.0));
		float arm = R * (0.55 + 0.75 * sh * sh), aw = abs(sp - 0.5) / 17.0 * TAU * r;
		d = min(d, max(aw - R * 0.035 * (0.4 + R * 0.5 / max(r, 0.2)), r - arm)); d = min(d, length(vec2(aw, r - arm)) - R * (0.05 + 0.07 * sh));
		float l = fract(w.x * 1.7 + hk * 9.0); float ln = R * 0.5 + (1.0 - exp(-boom_t * 0.8)) * 5.0 * ihash(vec2(floor(w.x * 1.7 + hk * 9.0), 3.0));
		d = min(d, max(max(abs(l - 0.5) / 1.7 - 0.07, abs(v.x) - R * 0.55), max(v.y, -v.y - ln)));
		vec3 pc = k % 3 == 0 ? vec3(1.0, 0.12, 0.48) : (k % 3 == 1 ? vec3(0.08, 0.82, 0.92) : vec3(1.0, 0.82, 0.05));
		lay(c, pa, pc * (0.8 + 0.3 * smoothstep(0.0, -0.5, d)), d, px, smoothstep(6.0, 4.6, boom_t));
	}
	c *= mix(1.0, rel, 0.9 - 0.35 * pa);
	// light: a lamp over each half; moths in it
	float L = 0.0;
	for (int k = -1; k <= 1; k += 2) { vec2 v = w - vec2(13.6 * float(k), 22.5); L += exp(-pow(abs(v.x) / (3.5 - v.y * 0.42), 2.0)) * (0.35 + 0.95 * exp(v.y * 0.085)); }
	float fl = 0.92 + 0.08 * beat * min(heat, 1.0) - 0.5 * step(0.93, fract(clock * 0.7)) * step(0.5, fract(clock * 9.0)) * step(0.5, mood.x);
	vec3 day = c * (vec3(0.20, 0.20, 0.34) + vec3(1.35, 1.10, 0.80) * L * fl);
	float lu = dot(c, vec3(0.30, 0.59, 0.11));
	vec3 uv_ = mix(c * vec3(0.10, 0.05, 0.34), max(mix(vec3(lu), c, 1.55), vec3(0.0)) * 1.55 * (0.80 + 0.40 * beat), pa) + vec3(0.02, 0.0, 0.07);      // ultraviolet: only the paint shines
	c = mix(day, uv_, drive);
	if (wet > 0.5) {
		float dy = G - p.y;
		vec3 road = vec3(0.030, 0.030, 0.042) * (0.6 + 0.8 * vnoise(p * 5.0));
		float pud = smoothstep(0.42, 0.62, vnoise(p * vec2(0.35, 1.0) + 3.0));
		c = road + c * mix(0.16, 0.62, pud) * exp(-dy * 0.16);
		if (dy < 0.55) c = vec3(0.10, 0.095, 0.11) * (0.5 + 0.6 * smoothstep(0.5, 0.05, dy)) * (0.4 + L * 0.7) * (1.0 - 0.6 * step(0.97, fract(p.x * 0.33)));
	}
	for (int k = 0; k < 6; k++) { float fk = float(k), t = clock * (1.1 + 0.2 * fk) + heat_t * 0.4; vec2 v = p - vec2((k % 2 == 0 ? -13.6 : 13.6) + 2.2 * sin(t * 1.3 + fk * 2.0) + 0.6 * sin(t * 4.1), 19.2 + 1.4 * sin(t * 1.7 + fk) + 0.4 * cos(t * 5.0));
		c += vec3(1.0, 0.92, 0.7) * smoothstep(0.13, 0.04, length(v * vec2(1.0 + 0.8 * step(0.5, fract(clock * 11.0 + fk * 0.3)), 1.0))) * 0.9; }
	c *= 1.0 - 0.30 * mood.x * vec3(0.0, 1.0, 1.0);
	ALBEDO = shown(c);
}
