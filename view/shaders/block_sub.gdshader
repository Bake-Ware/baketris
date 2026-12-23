shader_type spatial;
render_mode cull_back, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
#include "sub.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a its place in its piece (block_place)
varying flat vec4 att_;
#define turn att_.w
#define at_ att_.xyz      // its number in the piece from the head on, the piece's own number, a seed
varying flat vec3 mid_;
varying vec4 op_;
#define op op_.xyz
#define bub op_.w
varying vec3 on;
varying vec3 wn;
// Plates of the hull, enamelled, riveted, a weld where one goes on in the next; and each kind keeps something behind its glass, or something to
// turn: 0 a tank with a string of lights that live, 1 a port with a fish, 2 a port with a jelly and lamps on its arms, 3 a tube an eel
// lives in, 4 louvres before a lamp, 5 depth gauges, 6 valves. The sonar's beam sweeps the stack: what glows, glows up in it.

void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	vec3 mid = MODEL_MATRIX[3].xyz;
	mid_ = mid;
	ivec3 pl = block_place(inst.a);
	at_ = vec3(float(pl.x), float(pl.z), bk_h(float(pl.z) * 0.37 + float(bk_kind) * 0.11 + 0.2));
	vec3 v = block_weld(VERTEX, op);
	bub = 0.0;
	if (dying > 0.5) {
		// too deep: it is crushed like a can, and what air was in it goes up
		float k = bk2.y, s = bk_h(mid.x * 0.137 + floor(mid.y) * 0.713 + 0.31);
		float cr = smoothstep(0.0, 0.26 + 0.08 * s, k);
		vec3 d = normalize(op + 0.0001);
		float dent = vnoise(op.xy * 3.1 + op.z * 2.0 + s * 40.0) * 0.75 + vnoise(op.yz * 5.7 + s * 90.0) * 0.45;
		v *= 1.0 + 0.25 * smoothstep(0.0, 0.05, k) - cr * (0.10 + 0.72 * dent) * (1.0 - 0.3 * abs(d.y));
		v.xy += (vec2(vnoise(vec2(k * 60.0, s * 50.0)), vnoise(vec2(s * 50.0, k * 60.0))) - 0.5) * 0.22 * cr;
		float b = smoothstep(0.34, 0.46, k + 0.05 * s);
		bub = step(0.34, k + 0.05 * s);
		float t = max(k + 0.05 * s - 0.34, 0.0);
		vec3 ball = d * (0.32 + 0.24 * s) * b * (1.0 - smoothstep(0.86, 1.0, k)) * (1.0 + 0.045 * sin(d.y * 4.0 + k * 60.0));
		ball += vec3(sin(t * 16.0 + s * 20.0) * 0.45 * t * 2.0, 13.0 * t * t * (1.2 + s) + 1.6 * t, 1.0 * t);
		v = mix(v, ball, bub);
		v.z += 1.3 * smoothstep(0.0, 0.10, k);                        // (before what comes down into its place)
		bn = normalize(mix(bn, d, bub));
	}
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	wn = normalize(mat3(MODEL_MATRIX) * bn);
	bk_light.a = CUSTOM1.x * dying;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, wn, step(0.9, piece));
}
const vec3 SUN = vec3(-0.42, 0.70, 0.58);
const vec3 BRASS = vec3(0.70, 0.40, 0.13);
float seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }
// something bright and round lit from above: m how far it bulges at a place (its normal's xy)
vec3 metal(vec3 c, vec2 m) {
	m *= min(1.0, 0.99 / max(length(m), 0.001));
	vec3 n = vec3(m, sqrt(max(1.0 - dot(m, m), 0.0)));
	float l = clamp(dot(n, SUN), 0.0, 1.0);
	return c * (0.22 + 0.95 * l) + vec3(1.0, 0.92, 0.75) * pow(l, 14.0) * 0.55;
}
// a ring of width w round d = 0
vec3 ring(vec3 c, vec3 under, float d, vec2 dir, float w, float px) {
	return mix(under, metal(c, dir * clamp(d / w, -1.0, 1.0) * 0.95), smoothstep(w + px * 0.5, w - px * 0.5, abs(d)));
}
// glass over it
vec3 glass(vec3 c, vec2 m) {
	float r = dot(m, m);
	c *= 1.0 - 0.45 * r * r;
	c += vec3(0.65, 0.85, 0.95) * (smoothstep(0.20, 0.05, abs(length(m - vec2(0.10, -0.12)) - 0.78)) * smoothstep(0.35, 0.85, dot(normalize(m + 0.001), vec2(-0.6, 0.8))) * 0.55);
	c += vec3(0.8, 0.95, 1.0) * smoothstep(0.10, 0.03, length((m - vec2(0.38, -0.46)) * vec2(1.0, 1.0))) * 0.35;
	return c;
}
void fragment() {
	vec3 col = inst.rgb;
	vec3 n = normalize(wn);
	vec2 p = face_xy(op, on), tq = face_uv(op + bk_org, on);
	bool face = on.z > 0.5, front = face || bk.y < 0.5;       // (one by itself has its fitting on every side: a blast turns them over)
	vec2 o2 = face ? op.xy : p;
	vec3 oq = block_in(op);
	float e = 0.5 - max(abs(oq.x), abs(oq.y));
	if (!face) e = 0.5 - max(abs(p.x), abs(p.y));
	float px = fwidth(tq.x) + fwidth(tq.y);
	bool wu = bk_has(bk.y, 1), wd = bk_has(bk.y, 2), wl = bk_has(bk.y, 4), wr = bk_has(bk.y, 8);
	int welds = int(wu) + int(wd) + int(wl) + int(wr);
	vec2 wp2 = mid_.xy + op.xy;
	float ago = bk_who == 2 ? 0.0 : sb_glow(wp2 - vec2(0.0, 10.0));
	float lit = 0.62 + 1.25 * ago + 0.10 * beat * heat + 0.35 * piece + (bk_who == 2 ? 0.35 : 0.0);
	vec3 gl = mix(col, vec3(1.0), 0.10) * (bk_kind == 2 ? vec3(1.35, 1.30, 0.9) : vec3(1.05, 1.05, 1.0));          // what lives in there glows in the plate's colour
	vec3 deep = col * col * 0.10 + vec3(0.002, 0.010, 0.016);
	// the plate: enamel, thick, worn to the steel at its edges, a tear of rust under its rivets
	float ns = vnoise(tq * 5.0 + 3.0), nf = vnoise(tq * vec2(17.0, 13.0));
	vec3 c = mix(col * 0.52, col * 0.80, ns * 0.5 + 0.35);
	float wear = smoothstep(0.66, 0.72, ns * 0.55 + nf * 0.35 + (0.09 - e) * 3.2);
	c = mix(c, vec3(0.30, 0.34, 0.38) * (0.7 + 0.6 * nf), wear * 0.9);
	c *= 1.0 - 0.45 * smoothstep(0.58, 0.66, ns * 0.55 + nf * 0.35 + (0.09 - e) * 3.2) * (1.0 - wear);
	c *= 1.0 - 0.35 * smoothstep(0.55, 0.95, vnoise(vec2(tq.x * 9.0, tq.y * 1.3)));
	vec2 sk = sign(op.xy) * smoothstep(vec2(0.37), vec2(0.49), abs(oq.xy));
	if (face) n = normalize(n + vec3(sk * 1.25, 0.0));
	c *= vec3(0.30, 0.36, 0.42) + vec3(0.92, 0.86, 0.74) * max(dot(n, SUN), 0.0);
	if (front) {
		c += vec3(0.6, 0.7, 0.75) * smoothstep(0.030, 0.0, abs(e - 0.085)) * smoothstep(0.1, 0.5, dot(normalize(sk + 0.0001), SUN.xy)) * 0.14;
		// welds
		vec2 a = 0.5 - abs(o2);
		float ws = min((o2.x > 0.0 ? wr : wl) ? a.x : 9.0, (o2.y > 0.0 ? wu : wd) ? a.y : 9.0);
		float al = a.x < a.y ? o2.y : o2.x;
		c = mix(c, vec3(0.34, 0.36, 0.38) * (0.75 + 0.5 * sin(al * 70.0)) * 0.9, smoothstep(0.034, 0.024, ws) * step(0.02, e));
		c *= 1.0 - 0.4 * smoothstep(0.03, 0.0, abs(ws - 0.045));
		// rivets
		vec2 rq = abs(o2) - 0.385;
		bool bx = !(o2.x > 0.0 ? wr : wl), by = !(o2.y > 0.0 ? wu : wd);
		if (bx || by) {
			float r = length(rq);
			c *= 1.0 - 0.5 * smoothstep(0.085, 0.05, r);
			c = mix(c, metal(mix(col, vec3(0.6, 0.62, 0.64), 0.55), rq * sign(o2) / 0.052), smoothstep(0.052 + px * 0.5, 0.052 - px * 0.5, r));
		}
		// what it has got
		if (bk_kind == 0) {                                   // a tank as long as the piece
			bool up = wu || wd || !(wl || wr);
			vec2 q = up ? o2 : vec2(o2.y, o2.x);
			bool e1 = up ? wu : wr, e0 = up ? wd : wl;
			float ov = q.y > 0.0 ? (e1 ? 0.0 : max(q.y - 0.10, 0.0)) : (e0 ? 0.0 : min(q.y + 0.10, 0.0));
			vec2 m = vec2(q.x, ov);
			float d = length(m) - 0.25;
			float aw = up ? tq.y : tq.x;
			if (d < 0.0) {
				vec3 g = deep + gl * 0.10 * lit;
				float sw = 0.10 * sin(aw * 3.2 + clock * 1.2) + 0.03 * sin(aw * 9.0 - clock * 2.0);
				float ln = abs(q.x - sw);
				float bd = fract(aw * 4.0 - clock * 0.35), id = floor(aw * 4.0 - clock * 0.35);
				float puls = 0.55 + 0.45 * sin(id * 1.3 - clock * 5.0);
				g += gl * smoothstep(0.022 + px * 0.5, 0.0, ln) * 0.6 * lit;
				float bead = length(vec2(q.x - sw, (bd - 0.5) / 4.0));
				g += mix(gl, vec3(1.0), 0.45) * smoothstep(0.075, 0.045, bead) * puls * lit * 0.95 + gl * exp(-bead * 11.0) * 0.55 * lit;
				float hair = abs(abs(q.x - sw) - 0.05 - 0.10 * bd) + 0.02;                                    // threads that hang off it
				g += gl * smoothstep(0.035, 0.015, hair) * (1.0 - bd) * 0.5 * lit;
				c = glass(g, up ? m / 0.25 : m.yx / 0.25);
			}
			c = ring(BRASS, c, d - 0.035, normalize(up ? m : m.yx), 0.035, px);
			float band = abs(fract(aw) - 0.5) - 0.47;                                                       // straps where the plates meet
			c = mix(c, metal(BRASS, vec2(up ? q.x / 0.31 : (fract(aw + 0.5) - 0.5) / 0.045 * 0.5, up ? (fract(aw + 0.5) - 0.5) / 0.045 * 0.5 : q.x / 0.31)), smoothstep(px * 0.5, -px * 0.5, abs(fract(aw + 0.5) - 0.5) - 0.045) * step(abs(q.x), 0.31) * step(0.05, e));
			band *= 1.0;
		} else if (bk_kind == 1 || (bk_kind == 2 && welds != 1)) {      // a port
			bool big = bk_kind == 1 && welds >= 2;
			vec2 q = big ? p - vec2(wr ? 0.5 : -0.5, wu ? 0.5 : -0.5) : p;
			float R = big ? 0.62 : 0.30, W = big ? 0.085 : 0.055, r = length(q);
			if (r < R + 0.01) {
				vec2 m = q / R, u = q * (bk_kind == 2 ? 1.10 : big ? 0.80 : 1.50);
				float s = at_.z * 20.0;
				vec3 g = mix(deep * 0.8, deep + gl * 0.30, smoothstep(-1.0, 1.0, m.y)) * (0.7 + 0.5 * lit);
				vec2 bq = u * 7.0 - vec2(0.0, clock * 0.9);
				g += gl * smoothstep(0.16, 0.10, abs(length(fract(bq) - 0.5) - 0.16)) * step(0.78, hash21(floor(bq) + 40.0)) * 0.30;
				if (bk_kind == 1) {                            // a fish that goes round and round
					float t = clock * 0.9 + s;
					vec2 f = vec2(0.24 * sin(t), 0.13 * sin(t * 1.7 + 1.0));
					float dx = cos(t) >= 0.0 ? 1.0 : -1.0;
					vec2 l = (u - f) * vec2(dx, 1.0);
					l.x *= 1.0 / max(abs(cos(t)), 0.40);
					l.y += 0.035 * sin(l.x * 10.0 - clock * 9.0) * smoothstep(0.1, -0.3, l.x);
					float body = length(l * vec2(0.72, 1.25)) - 0.150;
					float tail = max(max(l.x + 0.17, -0.36 - l.x), abs(l.y) - 0.035 - 0.62 * max(-l.x - 0.19, 0.0));
					float fin = max(abs(l.x + 0.02) - 0.09, abs(l.y - 0.13) - 0.045 + 0.3 * abs(l.x));
					float fi = min(body, min(tail, fin));
					vec3 fc = mix(vec3(1.0, 0.27, 0.02), vec3(1.0, 0.62, 0.15), smoothstep(-0.02, 0.12, l.y));
					fc = mix(fc, vec3(1.0, 0.95, 0.85), smoothstep(0.030, 0.014, min(abs(l.x - 0.03 - 1.2 * l.y * l.y), abs(l.x + 0.12 + l.y * l.y))));
					g += vec3(1.0, 0.45, 0.12) * exp(-max(fi, 0.0) * 11.0) * 0.28 * lit;
					g = mix(g, fc * min(lit, 1.2) * 0.95, smoothstep(px, -px, fi));
					g = mix(g, vec3(1.0), smoothstep(px, -px, length(l - vec2(0.115, 0.03)) - 0.040));
					g = mix(g, vec3(0.0), smoothstep(px, -px, length(l - vec2(0.125, 0.03)) - 0.021));
				} else {                                       // a jelly
					float pu = 0.5 + 0.5 * sin(clock * 3.0 + s);
					vec2 l = u - vec2(0.10 * sin(clock * 0.7 + s), 0.06 + 0.06 * pu);
					float w = 0.21 + 0.05 * pu, d = max(length(l * vec2(0.21 / w, 1.15)) - 0.21, -0.03 - l.y);
					vec3 jc = vec3(0.35, 0.95, 1.0);
					g += jc * exp(-max(d, 0.0) * 12.0) * 0.30 * lit;
					float tn = 0.0;
					for (int i = -1; i <= 1; i++) tn = max(tn, smoothstep(0.030, 0.008, abs(l.x - float(i) * w * 0.55 - 0.030 * sin(l.y * 16.0 + clock * 4.0 + float(i)))));
					g += jc * tn * step(l.y, -0.02) * smoothstep(-0.40, -0.05, l.y) * 0.9 * lit;
					g = mix(g, mix(jc, vec3(1.0), 0.15 + 0.6 * smoothstep(0.02, 0.20, l.y)) * lit * (0.85 + 0.15 * cos(l.x * 30.0)), smoothstep(px, -px, d) * 0.9);
				}
				c = glass(g, m);
			}
			c *= 1.0 - 0.45 * smoothstep(0.10, 0.0, r - R - W * 2.0) * step(R + W * 2.0, r);
			c = ring(BRASS, c, r - R - W, q / max(r, 0.001), W, px);
			float ba = atan(q.y, q.x) / 6.28318 * (big ? 10.0 : 6.0);
			vec2 bv = vec2((fract(ba) - 0.5) / (big ? 10.0 : 6.0) * 6.28318 * r, r - R - W);
			c = mix(c, metal(vec3(0.72, 0.50, 0.24), bv / (W * 0.55)) * 1.1, smoothstep(px * 0.5, -px * 0.5, length(bv) - W * 0.50));
		} else if (bk_kind == 2) {                             // a lamp in a cage
			float r = length(p), R = 0.215;
			if (r < R) {
				vec3 g = gl * (0.30 + 0.75 * smoothstep(R, 0.0, r)) * lit + vec3(1.0, 0.95, 0.8) * exp(-r * r * 60.0) * 0.7 * lit;
				float cage = min(abs(p.x), abs(p.y));
				g = mix(g, vec3(0.05), smoothstep(0.026, 0.016, cage) * 0.85);
				c = glass(g, p / R);
			}
			c = ring(BRASS, c, r - R - 0.035, p / max(r, 0.001), 0.040, px);
		} else if (bk_kind == 3) {                             // the eel's tube, round its corners
			float sp = block_spine(o2), R = 0.215;
			const float H = 0.01;
			vec2 gr = vec2(block_spine(o2 + vec2(H, 0.0)) - block_spine(o2 - vec2(H, 0.0)), block_spine(o2 + vec2(0.0, H)) - block_spine(o2 - vec2(0.0, H))) / (2.0 * H);
			// along the tube, on from block to block: its number and which side it came in by
			ivec3 pl = block_place(inst.a);
			vec2 in_ = pl.y == 1 ? vec2(0.0, 1.0) : pl.y == 2 ? vec2(0.0, -1.0) : pl.y == 4 ? vec2(-1.0, 0.0) : vec2(1.0, 0.0);
			if (pl.x == 0) in_ = -in_;
			vec2 out_ = vec2(0.0);
			if (wu && in_.y < 0.5) out_ = vec2(0.0, 1.0); else if (wd && in_.y > -0.5) out_ = vec2(0.0, -1.0); else if (wl && in_.x > -0.5) out_ = vec2(-1.0, 0.0); else if (wr && in_.x < 0.5) out_ = vec2(1.0, 0.0); else out_ = -in_;
			float ki = max(dot(o2, in_), 0.0), ko = max(dot(o2, out_), 0.0);
			float s = at_.x + (ki > ko ? -ki : ko), side = ki > ko ? dot(o2, vec2(in_.y, -in_.x)) : dot(o2, vec2(-out_.y, out_.x));
			if (sp < R) {
				vec3 g = deep + gl * 0.12 * lit;
				float hd = mod(clock * 1.1 + at_.z * 5.0, 6.4) - 1.0, u = hd - s;                              // how far behind its nose
				float w = 0.115 * smoothstep(0.0, 0.16, u) * (1.0 - 0.75 * smoothstep(0.8, 2.3, u)) * step(u, 2.4);
				float wv = 0.055 * sin(u * 7.0 + clock * 6.0) * smoothstep(0.1, 0.5, u);
				float d = abs(side - wv) - w;
				float in_eel = step(0.0, u) * step(u, 2.4);
				g += gl * exp(-max(d, 0.0) * 12.0) * 0.5 * lit * smoothstep(-0.3, 0.1, u) * smoothstep(2.8, 2.0, u);
				vec3 ec = mix(gl, vec3(1.0, 1.0, 0.25), 0.55) * (0.55 + 0.75 * step(0.55, fract(u * 5.0 - clock * 1.5))) * lit;
				g = mix(g, ec, smoothstep(px, -px, d) * in_eel);
				g = mix(g, vec3(0.0), smoothstep(0.034, 0.022, length(vec2(u - 0.13, abs(side - wv) - 0.045))) * in_eel);
				vec2 bq = tq * 6.0 - vec2(0.0, clock * 0.8);
				g += gl * smoothstep(0.16, 0.10, abs(length(fract(bq) - 0.5) - 0.16)) * step(0.80, hash21(floor(bq) + 40.0)) * 0.35;
				c = glass(g, gr * sp / R);
			}
			c = ring(BRASS, c, sp - R - 0.030, gr, 0.034, px);
		} else if (bk_kind == 4) {                             // louvres
			float d = 0.17 - e;
			c *= 1.0 - 0.5 * smoothstep(0.05, 0.0, abs(d));
			if (d < 0.0) {
				float s = fract(tq.y * 5.0);
				vec3 slat = metal(mix(col, vec3(0.5), 0.15) * 0.75, vec2(0.0, 0.9 - 1.5 * s)) * (0.55 + 0.45 * smoothstep(0.42, 0.52, s));
				float lamp = 0.65 + 0.35 * sin(tq.x * 2.0 + clock * 1.7);
				vec3 in2 = mix(gl, vec3(1.0, 0.9, 1.0), 0.25) * lamp * lit * 1.25;
				c = mix(in2, slat, smoothstep(0.34 - px * 2.5, 0.34 + px * 2.5, s));
				c *= 1.0 - 0.6 * smoothstep(0.07, 0.0, -d);
			}
			c = mix(c, metal(vec3(0.40, 0.43, 0.46), vec2(0.0, 0.3)), smoothstep(0.018 + px * 0.5, 0.010, abs(d)));
		} else if (bk_kind == 5) {                             // gauges: they know how deep they are
			float r = length(p), R = 0.29;
			if (r < R + 0.01) {
				float a = atan(p.x, p.y);
				vec3 g = mix(vec3(0.78, 0.84, 0.66), gl, 0.30) * (0.42 + 0.42 * lit) * (1.0 - 0.25 * r / R);
				g = mix(g, vec3(0.85, 0.08, 0.03), smoothstep(px, -px, abs(r - 0.235) - 0.026) * step(1.0, a) * step(a, 2.4));
				float tk = abs(fract(a / 6.28318 * 12.0 + 0.5) - 0.5) / 12.0 * 6.28318 * r;
				g = mix(g, vec3(0.02), smoothstep(px, -px, abs(r - 0.232) - 0.034) * smoothstep(0.016 + px * 0.5, 0.008, tk) * step(abs(a), 2.4));
				float dp = clamp((mid_.y - 0.5) / 20.0, 0.0, 1.0);
				float na = mix(1.9, -2.1, bk_who == 2 ? 0.6 : dp) + 0.07 * sin(clock * 9.0 + at_.x * 2.0) + gust.x * 0.8 * sin(clock * 30.0);
				vec2 nd = vec2(sin(na), cos(na));
				g = mix(g, vec3(0.03, 0.03, 0.04), smoothstep(px, -px, seg(p, -nd * 0.07, nd * 0.21) - 0.018));
				g = mix(g, metal(BRASS, p / 0.05), smoothstep(px, -px, r - 0.045));
				c = glass(g, p / R * 0.9);
			}
			c = ring(BRASS, c, r - R - 0.035, p / max(r, 0.001), 0.040, px);
		} else {                                               // valves
			float r = length(p), a = atan(p.y, p.x);
			c *= 1.0 - 0.50 * smoothstep(0.42, 0.34, r);
			c = mix(c, gl * 0.55 * lit, smoothstep(0.022 + px * 0.5, 0.010, abs(r - 0.385)));                // the light behind it
			float ta = a + at_.x * 0.9 + (bk_who == 2 ? 0.0 : 1.2 * exp(-sb_ago(mid_.xy - vec2(0.0, 10.0)) * 6.0)) + gust.x * 0.4;
			float sp = abs(fract(ta / 6.28318 * 5.0) - 0.5) / 5.0 * 6.28318 * r;
			vec3 wh = mix(col, vec3(1.0), 0.12);
			float sh = length(p - vec2(0.03, -0.045));                                                       // its shadow
			c *= 1.0 - 0.45 * smoothstep(0.02, 0.0, abs(sh - 0.285) - 0.045);
			c = mix(c, metal(wh, vec2(0.0, 0.25)), smoothstep(px, -px, max(sp - 0.030, r - 0.28)));
			c = ring(wh, c, r - 0.285, p / max(r, 0.001), 0.052, px);
			c = mix(c, metal(BRASS, p / 0.085), smoothstep(px, -px, r - 0.075));
		}
		// the beam: a line of light along its edges, and over the paint
		c += col * ago * (0.22 + 0.9 * smoothstep(0.05, 0.0, e));
	}
	c *= 1.0 + 0.03 * heat;
	c += col * piece * 0.10;
	if (dying > 0.5) {
		if (bub > 0.5) {                                     // air under water: a mirror
			n = normalize(op);
			float f = 1.0 - clamp(n.z, 0.0, 1.0);
			c = mix(vec3(0.03, 0.16, 0.22), vec3(0.55, 0.95, 1.0), smoothstep(0.25, 0.95, f)) + col * 0.35;
			c += vec3(1.0) * smoothstep(0.90, 0.97, dot(n, SUN)) + vec3(0.6, 0.9, 1.0) * smoothstep(0.93, 0.97, dot(n, vec3(0.45, -0.55, 0.70))) * 0.5;
		} else {
			float cr = smoothstep(0.0, 0.3, bk2.y);
			float cs = abs(vnoise(tq * 4.0 + 30.0) - 0.5);                                                   // creases, water through them
			c = mix(c, vec3(0.65, 0.95, 1.0) * 1.3, smoothstep(0.05 * cr, 0.0, cs) * cr);
			c = mix(c, vec3(0.8, 1.0, 1.0), smoothstep(0.05, 0.0, bk2.y) * 0.8);
		}
	}
	// armed: the piece burns
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) {
		float edge = block_edge(op);
		float f = fbm(face_uv(op, on) * 3.0 + vec2(at_.z * 57.0, -clock * 3.0));
		vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), f) * (1.2 + 1.6 * edge * edge) * (0.8 + 0.3 * sin(clock * 14.0));
		c = mix(c, fire * 0.6, ar * (0.35 + 0.45 * f));
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = vec3(0.0), emi = max(c, 0.0);
	block_end(alb, emi, op, on);
	ALBEDO = alb + emi;
}
