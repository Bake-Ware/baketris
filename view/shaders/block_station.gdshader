shader_type spatial;
render_mode cull_back, fog_disabled;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
#include "relief.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a a seed
varying flat float turn;
varying vec4 op_;
#define op op_.xyz
#define loose op_.w      // a cleared one: how far gone
// Freight. Every piece is one container in a pale frame with bumpers at its corners: 0 ribbed, a stripe round it, 1 a tank behind a round
// hatch, 2 a crate with a warning on it, 3 quilted foil held by straps, 4 a reactor's cells behind glass, 5 a garden on its way,
// 6 a tool chest, grilles and handles. A cleared row lets go of its clamps: the crates burst, hang there a moment, turning, as nothing
// pulls at them, and then the lock beside them opens and they are gone.
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	RELIEF_ON(bn);
	RELIEF_AXES;
	vec3 at = MODEL_MATRIX[3].xyz;
	turn = morph_glow(at);
	loose = 0.0;
	VERTEX = block_weld(VERTEX, op);
	if (dying > 0.5) {
		float k = bk2.y;
		loose = k;
		vec3 c = CUSTOM0.xyz, q = VERTEX - c;
		float r1 = bk_h(CUSTOM0.w + at.x * 0.7 + 0.13), r2 = bk_h(CUSTOM0.w * 1.7 + at.x * 1.3 + 0.71), r3 = bk_h(CUSTOM0.w * 2.3 + at.x * 0.9 + 0.37);
		float t = max(k - 0.05, 0.0);
		float open_ = 1.0 - exp(-t * 9.0);                                 // off with a bang, and then slower and slower
		vec3 away = normalize(c + (vec3(r1, r2, r3) - 0.5) * 0.5 + vec3(0.0, 0.0, 0.15)) * (0.55 + 0.75 * r2) + vec3(0.0, 0.0, 1.1 + 0.9 * r3);
		float side = at.x + c.x < 0.0 ? -1.0 : 1.0;
		float suck = max(k - 0.33 - 0.10 * r1 - 0.10 * (1.0 - abs(at.x) / 5.0), 0.0) / 0.45;
		float go = suck * suck * (15.0 + 7.0 * r2);
		vec3 ax = normalize(vec3(r1, r2, r3) - 0.5 + 0.001);
		mat3 m = bk_rot(ax, open_ * (0.7 + 0.9 * r3) + t * 1.6 + go * 0.25);
		vec3 v = m * (q * (1.0 - smoothstep(0.80, 1.0, k)));
		v.x *= 1.0 + 0.9 * min(suck, 1.0);                                     // drawn long as it goes
		VERTEX = c + away * open_ + v + vec3(side * go, (0.35 * r1 - 0.1) * go * 0.25, -0.25 * go);
		bn = normalize(m * bn);
	}
	VERTEX = morph_shape(VERTEX, at);
	NORMAL = bn;
	bk_light.a = CUSTOM1.x * dying;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}
float box2(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
// crumpled foil: flat facets that meet in creases, as folds that cross at odd angles leave it
float foil(vec2 p) {
	p += 0.16 * vec2(vnoise(p * 1.1 + 3.0), vnoise(p * 1.1 + 19.0));
	float a = abs(fract(dot(p, vec2(0.93, 0.61))) - 0.5), b = abs(fract(dot(p, vec2(-0.55, 1.37)) + 0.31) - 0.5);
	float c = abs(fract(dot(p, vec2(1.71, -0.83)) + 0.13) - 0.5), d = abs(fract(dot(p, vec2(0.37, 2.30)) + 0.70 + a) - 0.5);
	return max(max(a, b * 0.95), c * 0.9) * 1.1 + 0.32 * abs(a - c) + 0.22 * d;
}
// a face, its height and what it is made of there. q across and along the piece, p in its square, m from the middle of a four
struct Sk { float h; vec3 c; float metal; float gloss; vec3 e; };
Sk skin(int kd, vec2 p, vec2 al, vec2 tq, vec3 b, vec2 m, vec3 col, float sd, int nth, bool single) {
	Sk s;
	float in_ = -b.z;                                                 // from the edge of the piece: 0..0.5
	s.h = 0.0; s.c = col; s.metal = 0.25; s.gloss = 0.55; s.e = vec3(0.0);
	vec3 pale = vec3(0.62, 0.65, 0.70);
	if (kd == 0) {                                                    // ribs across it, a white band along
		float r = abs(fract(al.x * 6.0) - 0.5) * 2.0;
		s.h = smoothstep(0.30, 0.60, r) * 0.055;
		s.c = col * (0.68 + 0.42 * smoothstep(0.2, 0.6, r));
		float bd = abs(al.y) - 0.075;
		s.c = mix(s.c, vec3(0.88, 0.90, 0.92) * (0.75 + 0.3 * r), step(bd, 0.0));
		s.c = mix(s.c, vec3(0.03, 0.04, 0.05), step(abs(bd - 0.022), 0.012));
	} else if (kd == 1) {                                             // a round hatch in the middle, a wheel to open it
		float R = single ? 0.30 : 0.68;
		float r = length(m), a = atan(m.y, m.x);
		s.c = col * 0.80;
		float u = R - r;
		s.h = smoothstep(0.0, 0.05, u) * 0.07;
		if (u > 0.0) s.c = col * 1.08;
		s.c = mix(s.c, pale, smoothstep(0.012, 0.0, abs(u - 0.07) - 0.045));
		s.h += 0.045 * smoothstep(0.012, 0.0, abs(u - 0.07) - 0.040);
		float bolt = length(vec2((fract(a / 6.2832 * 12.0) - 0.5) * 6.2832 / 12.0 * r, u - 0.07));
		s.h += 0.03 * smoothstep(0.032, 0.020, bolt);
		s.c = mix(s.c, vec3(0.20, 0.22, 0.26), smoothstep(0.036, 0.026, bolt));
		float g = R * 0.62;                                              // its window: stars go by in it
		if (r < g) {
			vec2 w = m / g;
			float z = sqrt(max(1.0 - dot(w, w), 0.0));
			s.c = mix(vec3(0.010, 0.030, 0.075), col * 0.45, smoothstep(0.55, 1.0, r / g));
			float liquid = smoothstep(0.02, -0.02, w.y - 0.10 - 0.09 * sin(w.x * 3.0 + clock * 1.4 + sd) - 0.04 * sin(w.x * 7.0 - clock * 2.0));
			s.e = mix(vec3(0.0), col * vec3(0.45, 0.95, 1.05) * (0.42 + 0.25 * w.y) + col * 0.14, liquid * smoothstep(1.0, 0.86, r / g));
			vec2 bg = w * 4.0 + vec2(0.0, -clock * 0.45 - heat_t * 0.2 + sd), bi = floor(bg);
			float h = ihash(bi), br = length(fract(bg) - 0.5 - 0.22 * vec2(sin(h * 40.0), cos(h * 60.0))) - 0.07 - 0.12 * fract(h * 7.0);
			s.e += vec3(0.35, 0.65, 0.85) * step(0.5, h) * smoothstep(0.045, 0.0, abs(br)) * liquid * smoothstep(1.0, 0.7, r / g);
			s.h = 0.06 + 0.10 * z; s.gloss = 1.0; s.metal = 0.0;
			s.e += vec3(0.9, 0.97, 1.0) * smoothstep(0.045, 0.02, abs(length(w - vec2(0.10, -0.12)) - 0.92)) * smoothstep(0.2, 0.7, dot(normalize(w + 0.001), normalize(vec2(-0.7, 0.75)))) * 0.45;
		}
		s.h *= smoothstep(0.02, 0.08, in_ - 0.02) * 0.9 + 0.1;
	} else if (kd == 2) {                                             // black and its colour, slanting; a plate with three rings
		float f = fract((tq.x + tq.y) * 1.5);
		float st = smoothstep(0.0, 0.03, f - 0.02) * smoothstep(0.0, 0.03, 0.52 - f);
		float rim = smoothstep(0.215, 0.205, in_);
		s.c = mix(col, mix(vec3(0.030, 0.028, 0.032), col, st), rim);
		s.h = 0.05 * (1.0 - rim);
		float d = box2(p, vec2(0.17), 0.03);
		if (d < 0.0 && in_ > 0.24) {
			float r = length(p), a = atan(p.y, p.x) + 1.5708;
			float tri = abs(fract(a / 6.2832 * 3.0 + 0.5) - 0.5) * 2.0;
			float sg = max(step(r, 0.035), step(abs(r - 0.10), 0.045) * step(tri, 0.50));
			s.c = mix(col * 0.92, vec3(0.03), sg);
			s.h += 0.02;
		}
	} else if (kd == 3) {                                             // foil in quilts, two straps
		float h1 = foil(tq);
		s.h = 0.20 * h1;
		s.c = mix(col * 0.62, col * 1.10 + vec3(0.02, 0.05, 0.04), clamp(h1 * 1.25, 0.0, 1.0));
		s.metal = 0.7; s.gloss = 0.80;
		if (nth == 1 || nth == 2) {                                         // one strap a square, in the middle of it, in its own colour
			float st = abs(al.x) - 0.070;
			if (st < 0.0) { s.h = 0.13; s.c = col * 0.26; s.metal = 0.0; s.gloss = 0.35; }
			else s.c *= mix(0.55, 1.0, smoothstep(0.0, 0.05, st));
			if (box2(al, vec2(0.105, 0.080), 0.025) < 0.0) { s.h = 0.16; s.c = mix(vec3(0.62, 0.65, 0.68), col, 0.25); s.metal = 0.7; s.gloss = 0.9; }
		}
	} else if (kd == 4) {                                             // cells that glow behind glass, one after another
		float w = box2(vec2(al.x - floor(al.x + 0.5), al.y), vec2(0.27, 0.20), 0.09);
		s.c = mix(col * 0.38, vec3(0.10, 0.11, 0.14), 0.4);
		s.h = 0.045;
		s.c = mix(s.c, pale, smoothstep(0.012, 0.0, abs(w - 0.030) - 0.022));
		s.h += 0.030 * smoothstep(0.012, 0.0, abs(w - 0.030) - 0.020);
		if (w < 0.0) {
			float cell = al.x * 5.0, f = abs(fract(cell) - 0.5) * 2.0;
			float rod = sqrt(max(1.0 - f * f, 0.0));
			float wave = 0.5 + 0.5 * sin(clock * 2.6 + heat_t * 1.2 - floor(cell) * 1.1 + sd);
			float fl = 0.75 + 0.25 * vnoise(vec2(cell * 2.0, al.y * 9.0 + clock * 2.0));
			s.c = vec3(0.01);
			s.e = (col * 1.05 + vec3(0.10, 0.02, 0.16)) * rod * rod * (0.42 + 0.55 * wave * wave) * fl + vec3(0.75, 0.6, 1.0) * pow(rod, 9.0) * (0.10 + 0.35 * wave);
			s.h = 0.02 + 0.02 * rod; s.gloss = 1.0; s.metal = 0.0;
		}
	} else if (kd == 5) {                                             // a garden under glass: leaves, a lamp over them
		float w = in_ - 0.15;
		s.c = col * 0.70; s.h = 0.055;
		if (w < 0.0) { s.h = 0.055; if (w > -0.022) { s.c = vec3(0.03, 0.04, 0.04); } }
		else {
			float dep = 0.0; vec3 lf = col * 0.26;
			for (int i = 0; i < 3; i++) {
				float fi = float(i);
				vec2 g = tq * (3.6 - 0.55 * fi) + fi * 3.7, gi = floor(g);
				float h = ihash(gi + fi * 31.0);
				vec2 q = fract(g) - 0.5 - 0.16 * vec2(sin(h * 40.0), cos(h * 30.0));
				float a = h * 6.2832 + 0.16 * sin(clock * 0.9 + h * 20.0 + tq.x);
				float r = length(q), an = atan(q.y, q.x) - a;
				float lobe = 0.16 + 0.25 * abs(cos(an * 2.5));
				if (r < lobe) {
					float v = 1.0 - r / lobe;
					vec3 g1 = mix(col * vec3(0.32, 0.52, 0.30), col * vec3(1.0, 1.12, 0.75), v * 0.6 + 0.2 * fi);
					lf = g1 * (0.55 + 0.25 * fi) * (0.75 + 0.5 * smoothstep(0.02, 0.05, abs(sin(an * 2.5)) * r));
					dep = 0.02 + 0.03 * fi + 0.03 * v;
					if (h > 0.80 && r < 0.09) { lf = vec3(0.95, 0.30, 0.36); dep += 0.02; }              // something in flower
				}
			}
			s.c = lf; s.e = lf * (0.42 + 0.12 * sin(clock * 0.8 + sd)); s.h = dep; s.metal = 0.0; s.gloss = 0.25;
			s.e += vec3(0.75, 0.95, 1.0) * smoothstep(0.045, 0.030, abs(fract((tq.x + tq.y) * 0.7 + 0.15) - 0.5) - 0.02) * 0.10;
		}
	} else {                                                         // a grille, a handle, a grille
		float gr = abs(fract(al.y * 9.0) - 0.5) * 2.0;
		float w = box2(vec2(al.x - floor(al.x + 0.5), al.y), vec2(0.30, 0.24), 0.05);
		s.c = col * 0.92; s.h = 0.055;
		bool hnd = (nth & 1) == 1;
		if (!hnd && w < 0.0) {
			s.h = 0.055 - 0.050 * smoothstep(0.35, 0.65, gr);
			s.c = mix(col * 0.80, vec3(0.020, 0.016, 0.018), smoothstep(0.35, 0.60, gr));
			s.e = vec3(1.0, 0.34, 0.06) * smoothstep(0.55, 0.9, gr) * (0.10 + 0.10 * sin(clock * 1.7 + al.x * 3.0 + sd));
		} else if (hnd) {
			float rec = box2(vec2(al.x - floor(al.x + 0.5), al.y), vec2(0.27, 0.16), 0.08);
			if (rec < 0.0) { s.c = vec3(0.030, 0.026, 0.030); s.h = 0.0; }
			vec2 q = vec2(al.x - floor(al.x + 0.5), al.y);
			float bar = box2(q, vec2(0.21, 0.045), 0.045);
			if (bar < 0.0) { s.c = vec3(0.66, 0.68, 0.72); s.metal = 0.8; s.h = 0.10 * sqrt(max(1.0 - pow(abs(q.y) / 0.045, 2.0), 0.0)) + 0.03; s.gloss = 0.95; }
		}
	}
	return s;
}
void fragment() {
	vec3 col = inst.rgb;
	float sd = floor(inst.a * 57.0) * 0.37 + bk_org.x * 0.7 + bk_org.y * 1.3;
	if (bk_who == 1 || dying > 0.5) sd = float(bk_kind);
	ivec3 place = block_place(inst.a);
	vec2 tq = face_uv(op + bk_org, on);
	float front = step(0.6, on.z);
	float px = fwidth(op.x) + fwidth(op.y) * 0.5 + 0.0004;
	vec2 p = op.xy;
	vec3 b = body_at(p, 0.10);
	bool up = (place.y & 3) != 0 && bk.y > 0.5;
	vec2 al = up ? vec2(p.y, p.x) : vec2(p.x, p.y);                        // along the piece, its square's middle 0
	bool single = bk.y < 0.5;
	vec2 m = body_mid(p);
	float e = 0.008 + px * 0.5;
	Sk s = skin(bk_kind, p, al, tq, b, m, col, sd, place.x, single);
	vec2 ex = vec2(e, 0.0), ey = vec2(0.0, e);
	Sk sx = skin(bk_kind, p + ex, up ? al + ey : al + ex, tq + ex, body_at(p + ex, 0.10), m + ex, col, sd, place.x, single);
	Sk sy = skin(bk_kind, p + ey, up ? al + ex : al + ey, tq + ey, body_at(p + ey, 0.10), m + ey, col, sd, place.x, single);
	vec2 lean = -clamp(vec2(sx.h - s.h, sy.h - s.h) / e, vec2(-1.3), vec2(1.3)) * 0.9;
	vec3 c = s.c, EMI = s.e;
	float metal = s.metal, gloss = s.gloss;
	// the frame round the whole of it, in its own colour, pale, scuffed; bumpers where it has corners
	float in_ = -b.z;
	float fr = smoothstep(0.085 + px, 0.085 - px, in_);
	float corner = step(0.25, min(abs(b.x), abs(b.y))) * step(in_, 0.13);
	vec2 cc = abs(p) - 0.5;
	bool cx = !bk_has(bk.y, p.x > 0.0 ? 8 : 4), cy = !bk_has(bk.y, p.y > 0.0 ? 1 : 2);
	float bump = cx && cy ? smoothstep(px, -px, max(-cc.x, -cc.y) - 0.175) * smoothstep(-px, px, 0.30 - (-cc.x - cc.y)) : 0.0;
	vec3 frame = mix(col, vec3(0.70, 0.73, 0.78), 0.30) * (0.86 + 0.28 * vnoise(tq * vec2(5.0, 31.0)));
	if (fr > 0.0) {
		float ridge = clamp((0.085 - in_) / 0.085, 0.0, 1.0);
		lean = mix(lean, b.xy * (smoothstep(0.55, 1.0, ridge) * 1.2) - b.xy * smoothstep(0.30, 0.0, ridge) * 0.8, fr);
		c = mix(c, frame, fr); EMI *= 1.0 - fr; metal = mix(metal, 0.45, fr); gloss = mix(gloss, 0.7, fr);
	}
	c = mix(c, c * 0.45, smoothstep(0.030, 0.0, abs(in_ - 0.098)) * (1.0 - fr) * 0.9);        // its shadow on what it holds
	if (bump > 0.0) {
		c = mix(c, vec3(0.085, 0.092, 0.105), bump); EMI *= 1.0 - bump; metal = mix(metal, 0.1, bump); gloss = mix(gloss, 0.35, bump);
		lean = mix(lean, b.xy * smoothstep(0.10, 0.0, in_) * 1.1, bump);
		float sc = length(abs(cc) - 0.085);
		if (sc < 0.034) { c = vec3(0.55, 0.57, 0.62) * (0.7 + 0.5 * step(0.012, abs(cc.x - cc.y) )); metal = 0.7; gloss = 0.9; }
	}
	vec3 n = normalize(vec3(lean, 1.0));
	if (front > 0.5) NORMAL = RELIEF(n);
	else { n = on; c = mix(col, vec3(0.5), 0.12) * (0.55 + 0.25 * step(0.3, abs(op.z))); EMI = vec3(0.0); metal = 0.3; gloss = 0.5; }
	c *= 0.90 + 0.18 * vnoise(tq * 7.0 + 3.0);                                // been about
	c = mix(c, vec3(0.46, 0.48, 0.52), smoothstep(0.76, 0.84, vnoise(tq * vec2(38.0, 6.0) + 40.0)) * smoothstep(0.55, 0.75, vnoise(tq * 2.3 + 8.0)) * 0.45 * front);
	// one lamp a container, that winks when it is ready
	if (place.x == 0 && front > 0.5) {
		vec2 at_ = vec2(0.0, 0.0);
		vec2 lp = vec2((bk_has(bk.y, 8) && !bk_has(bk.y, 4) ? -1.0 : 1.0) * 0.27, (bk_has(bk.y, 1) ? -1.0 : 1.0) * 0.452);
		float d = box2(p - lp, vec2(0.060, 0.020), 0.018);
		float on_ = 0.35 + 0.65 * step(0.45, fract(clock * 0.7 + sd * 0.61 + 0.5 * heat * 0.2));
		vec3 lc = mix(vec3(0.15, 1.0, 0.45), vec3(1.0, 0.22, 0.10), mood.x);
		c = mix(c, vec3(0.02), smoothstep(px, -px, d - 0.014));
		EMI = mix(EMI, lc * on_ * 1.2, smoothstep(px, -px, d));
		EMI += lc * on_ * 0.20 * exp(-max(d, 0.0) * 16.0);
	}
	// the sun through the window, cold; the Earth's blue from below
	vec3 h1 = normalize(vec3(-0.50, 0.62, 0.72)), h2 = normalize(vec3(0.35, -0.75, 0.55));
	float d1 = max(dot(n, h1), 0.0), g1 = pow(d1, mix(10.0, 60.0, gloss)), g2 = pow(max(dot(n, h2), 0.0), 9.0);
	float sweep = exp(-pow((p.x * 0.6 + p.y + bk_org.x * 0.6 + bk_org.y - fract(clock * 0.07 + heat_t * 0.03) * 60.0 + 14.0) * 1.1, 2.0));      // a light goes over them all
	EMI += c * (0.17 + 0.16 * d1) + (c * 0.5 + 0.30 * gloss) * g1 * (0.35 + 0.65 * gloss) * front * 0.75;
	EMI += vec3(0.10, 0.32, 0.62) * g2 * (0.16 + 0.35 * metal) * front;
	EMI += (c + 0.10) * sweep * front * 0.28;
	EMI += col * heat * beat * 0.030;
	vec3 ALB = c * (1.0 - 0.30 * metal);
	ROUGHNESS = mix(0.75, 0.22, gloss);
	SPECULAR = 0.5;
	if (dying > 0.5) {
		if (bk_light.a > 0.5) { ALB = vec3(0.10, 0.12, 0.15); EMI = col * 0.25; }
		float snap = exp(-abs(loose - 0.05) * 40.0);
		EMI += (vec3(0.6, 0.9, 1.0) * 0.5 + col * 0.6) * snap * 1.3;
		EMI += vec3(0.55, 0.85, 1.0) * smoothstep(0.42, 0.75, loose) * 0.35;
	}
	block_fire(ALB, EMI, tq, sd, smoothstep(-0.3, 0.0, b.z), armed * step(0.9, piece));
	EMI += col * piece * 0.10;
	EMI = mix(EMI, inst.rgb * 1.6 + 0.35, turn * 0.8);
	block_even(ALB, EMI);
	block_end(ALB, EMI, op, on);
	ALBEDO = ALB;
	EMISSION = EMI;
}
