shader_type spatial;
render_mode cull_disabled, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a its place in its piece
varying flat vec4 pt_;
#define plc ivec3(pt_.xyz)
#define turn pt_.w
varying vec3 op;
varying vec3 on;
varying vec3 wn;
varying flat vec2 ds_;
#define spin ds_.y
#define disc ds_.x      // how far it has become a record (a clear)
// Parts of a diner: every piece in one chrome moulding round what is lit in it. Each of the seven something else: a tube in which bubbles rise,
// a record that turns, a loudspeaker, chequers, a barber's stripe, buttoned vinyl, a table top's boomerangs. A clear plays them: singles that spin off.
vec3 chrome(vec3 n, vec3 tint) {                                 // the airbrushed kind: sky above, a dark horizon, warm floor
	float y = n.y * 0.92 + n.x * -0.25 + 0.10;
	vec3 c = y > 0.0 ? mix(vec3(0.92, 0.97, 1.0), vec3(0.16, 0.34, 0.62), smoothstep(0.02, 0.75, y)) : mix(vec3(0.05, 0.03, 0.05), vec3(0.86, 0.58, 0.46), smoothstep(0.0, -0.85, y));
	c += vec3(1.0) * smoothstep(0.10, 0.0, abs(y - 0.80)) * 0.7;
	return mix(c, c * (tint * 1.5 + 0.25), 0.28);
}
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	pt_.xyz = vec3(block_place(inst.a));                             // plc
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	disc = 0.0; spin = 0.0;
	vec3 mid = MODEL_MATRIX[3].xyz;
	vec3 v = block_weld(VERTEX, op);
	if (dying > 0.5) {
		float s = bk_h(mid.x * 0.31 + inst.a * 3.0 + 0.2), s2 = bk_h(mid.x * 0.17 + inst.a * 7.0 + 0.6);
		float k = clamp((bk2.y - 0.018 * abs(mid.x)) / 0.90, 0.0, 1.0), t = k * 1.05;
		float r = smoothstep(0.0, 0.14, k);
		disc = r;
		vec2 a = abs(op.xy);
		float m = max(a.x, a.y);
		vec2 round_ = length(op.xy) > 0.001 ? op.xy / length(op.xy) * m * 1.24 : op.xy;
		v.xy = mix(op.xy, round_, r);
		op.xy = mix(op.xy, round_ / 1.24, r);                    // (0.5 at its edge)
		v.z = mix(v.z, sign(v.z) * 0.022, r);
		bn = normalize(mix(bn, vec3(0.0, 0.0, sign(on.z + 0.0001)), r));
		spin = t * 26.0 * (s2 > 0.5 ? 1.0 : -1.0);
		float go = max(t - 0.16, 0.0), side = s > 0.5 ? 1.0 : -1.0;
		vec3 ax = normalize(vec3(0.7 * side, 0.6, 0.25));
		mat3 q = bk_rot(ax, go * (3.0 + 6.0 * s2) * side);
		v = q * (v * (1.0 + 0.30 * sin(3.1416 * min(t * 3.0, 1.0)) - 0.35 * smoothstep(0.75, 1.0, k)));
		bn = q * bn;
		v += vec3(side * (4.0 + 11.0 * s) * go + mid.x * 0.5 * go, (7.0 + 7.0 * s2) * go - 16.0 * go * go, 0.75 * r + 5.0 * go);
	}
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	wn = normalize(mat3(MODEL_MATRIX) * bn);
	bk_light.a = 0.0;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, wn, step(0.9, piece));
}
vec3 record(vec2 p, vec3 col, float an, float px) {              // p: 0.5 at its edge
	float r = length(p), a = atan(p.y, p.x);
	float px2 = px * 0.7;
	vec3 c = vec3(0.020, 0.018, 0.024);
	float gl = pow(abs(cos(a - 0.9)), 14.0) + 0.6 * pow(abs(cos(a + 0.65)), 22.0);      // the light on its grooves stands still
	float gr = 0.7 + 0.3 * sin(r * 260.0) * (1.0 - smoothstep(0.006, 0.02, px));
	c += vec3(0.62, 0.70, 0.85) * gl * 0.55 * gr * step(r, 0.485);
	c *= 1.0 - 0.6 * smoothstep(0.008 + px2, 0.0, abs(r - 0.385));
	vec2 q = vec2(p.x * cos(an) - p.y * sin(an), p.x * sin(an) + p.y * cos(an));
	vec3 l = mix(col, vec3(1.0, 0.95, 0.85), smoothstep(-px2, px2, max(abs(q.y - 0.10) - 0.045, abs(q.x) - 0.13) * -1.0));
	l = mix(l, vec3(1.0, 0.95, 0.85), smoothstep(px2, -px2, abs(r - 0.225) - 0.008));
	l = mix(l, col * 0.35, smoothstep(px2, -px2, max(abs(q.y + 0.10) - 0.012, abs(q.x) - 0.10)));
	l = mix(l, col * 0.35, smoothstep(px2, -px2, max(abs(q.y + 0.145) - 0.010, abs(q.x) - 0.06)));
	c = mix(c, l, smoothstep(px2, -px2, r - 0.255));
	return mix(c, vec3(0.01), smoothstep(px2, -px2, r - 0.065));
}
void fragment() {
	vec3 col = inst.rgb;
	float px = fwidth(op.x) + fwidth(op.y);
	vec2 tq = op.xy + bk_org.xy;
	vec3 bq = block_in(op);
	vec2 a = abs(bq.xy);
	vec3 cream = vec3(0.98, 0.90, 0.74);
	float rim = max(a.x, a.y);
	vec2 rn = a.x > a.y ? vec2(sign(bq.x), 0.0) : vec2(0.0, sign(bq.y));
	if (rim > 0.30 && min(a.x, a.y) > 0.30) rn = normalize(sign(bq.xy) * max(a - 0.30, 0.001));      // round its corners
	float e = min(a.x, a.y) > 0.30 ? 0.30 + length(a - 0.30) : rim;
	vec3 c;
	if (disc > 0.5) c = record(op.xy, col, spin, px) * (1.0 + 0.5 * smoothstep(0.3, 0.9, abs(wn.y)));
	else if (abs(on.z) < 0.55) c = chrome(normalize(vec3(on.xy, 0.25)), col) * 0.75;
	else {
		// what is in it
		vec3 l = normalize(vec3(-0.45, 0.70, 0.55));
		vec3 g = col, n = vec3(0.0, 0.0, 1.0);
		float gloss = 1.0, lit = 0.0;
		bool up = bk_has(bk.y, 1) || bk_has(bk.y, 2);
		vec2 c4 = op.xy - vec2(bk_has(bk.y, 8) ? 0.5 : (bk_has(bk.y, 4) ? -0.5 : 0.0), bk_has(bk.y, 1) ? 0.5 : (bk_has(bk.y, 2) ? -0.5 : 0.0));
		if (bk_kind == 0) {                                          // I: the tube; bubbles run along it, up if it stands
			float s = up || bk.y < 0.5 ? op.x : op.y, u = up || bk.y < 0.5 ? tq.y : tq.x;
			float R = 0.235, q = clamp(s / R, -1.0, 1.0);
			g = col * (0.22 + 0.12 * step(0.5, fract(u * 6.0)));                                     // fluted plastic behind it
			if (abs(s) < R) {
				float z = sqrt(1.0 - q * q);
				lit = 1.0;
				g = col * (0.70 + 0.75 * z) + vec3(1.0, 0.75, 0.55) * z * z * 0.18;
				for (int i = 0; i < 2; i++) {
					float f = float(i), sz = 3.4 + 2.0 * f, w = u * sz - (clock * (1.5 + 0.8 * f) + heat_t * (0.9 + 0.3 * f));
					float h = ihash(vec2(floor(w), f + floor(bk_org.x)));
					vec2 b = vec2((s - (h - 0.5) * 0.22 - 0.02 * sin(clock * 5.0 + h * 9.0)) * sz, fract(w) - 0.5);
					float rr = 0.17 + 0.17 * h, d = length(b);
					g += vec3(1.0, 0.95, 0.85) * (smoothstep(0.09, 0.0, abs(d - rr)) * 0.85 + smoothstep(0.12, 0.0, length(b - vec2(-0.3, 0.3) * rr)) * 0.6);
				}
				g += vec3(1.0) * smoothstep(0.16, 0.02, abs(q + 0.50)) * 0.55;
			}
		} else if (bk_kind == 1) {                                   // O: a record as big as the piece, turning
			float big = bk.y > 0.5 ? 1.72 : 0.80;
			vec2 q = c4 / big;
			g = length(q) < 0.5 ? record(q, col * 1.15, -(clock * 2.2 + heat_t * 0.7), px / big) : mix(col * 0.75, cream, 0.12);
			if (length(q) < 0.5) gloss = 0.25;
			lit = 0.35;
		} else if (bk_kind == 2) {                                   // T: a loudspeaker's cloth of gold, a star on each block's middle
			vec2 w = fract(tq * 8.0) - 0.5;
			g = mix(col * 0.36, col * 1.05 + 0.06, smoothstep(0.42, 0.10, length(w)));
			float an = atan(op.x, op.y), r = length(op.xy);
			float st = r * (1.0 + 0.62 * cos(an * 5.0 + 3.1416) * -1.0) ;
			float d = r - mix(0.255, 0.105, abs(fract(an * 5.0 / 6.2832) - 0.5) * 0.0 + smoothstep(0.0, 1.0, abs(fract(an * 5.0 / 6.2832 + 0.5) * 2.0 - 1.0)));
			d = r - mix(0.105, 0.27, pow(abs(fract(an * 5.0 / 6.2832 + 0.5) * 2.0 - 1.0), 1.7));
			float fac = sign(fract(an * 5.0 / 6.2832) - 0.5);
			vec3 sc = chrome(normalize(vec3(sin(an + fac * 0.9), cos(an + fac * 0.9), 0.4)), col);
			g = mix(g * (1.0 - 0.6 * smoothstep(0.06, 0.0, d)), sc, smoothstep(px, -px, d) * step(st, 9.0));
			g *= 1.0 + 0.25 * beat * min(heat, 1.0);
		} else if (bk_kind == 3) {                                   // S: chequers
			vec2 q = floor(tq * 4.0 + 0.0001); vec2 f = abs(fract(tq * 4.0) - 0.5);
			g = mix(col * 0.95, cream, step(0.5, mod(q.x + q.y, 2.0) * 0.5 + 0.0 + (mod(q.x + q.y, 2.0) > 0.5 ? 0.5 : 0.0)));
			g *= 1.0 - 0.35 * smoothstep(0.46, 0.5, max(f.x, f.y));
		} else if (bk_kind == 4) {                                   // Z: a barber's pole: a stripe that winds along it
			float R = 0.29, d = block_spine(op.xy), z = sqrt(max(1.0 - d * d / (R * R), 0.0));
			float s = fract((tq.x + tq.y) * 1.5 - clock * 0.35 - heat_t * 0.22);
			g = mix(col, cream, smoothstep(0.30 - px, 0.30, abs(s - 0.5)) );
			g = d < R ? g * (0.45 + 0.75 * z) + vec3(0.9) * smoothstep(0.12, 0.0, abs(d - 0.12)) * 0.25 * step(0.0, op.y - op.x) : col * 0.20;
			lit = 0.5;
		} else if (bk_kind == 5) {                                   // J: buttoned vinyl
			vec2 q = vec2(tq.x + tq.y, tq.x - tq.y) * 2.0, f = fract(q) - 0.5, f2 = f;
			float d = length(max(abs(f) - 0.02, 0.0));
			n = normalize(vec3((f.x + f.y) * 1.3, (f.x - f.y) * 1.3, 1.0));
			g = col * (0.36 + 0.95 * smoothstep(0.0, 1.0, dot(n, l))) * (1.0 - 0.55 * smoothstep(0.06, 0.0, 0.5 - max(abs(f.x), abs(f.y))));
			g += vec3(1.0) * smoothstep(0.93, 0.99, dot(n, normalize(vec3(-0.35, 0.55, 0.9)))) * 0.5;
			vec2 b = (fract(q + 0.5) - 0.5); float bd = length(b);
			g = mix(g, chrome(normalize(vec3(b.x + b.y, b.x - b.y, 0.12)), col), smoothstep(0.10 + px * 2.0, 0.10, bd));
			gloss = 0.35;
			d = f2.x;
		} else {                                                     // L: the table tops' boomerangs
			g = mix(cream, col, 0.80);
			vec2 q = tq * 1.55, i = floor(q);
			for (int k = 0; k < 2; k++) {
				vec2 j = floor(q + 0.5 * float(k)); float h = ihash(j + 40.0 * float(k)), an = h * 6.28;
				vec2 b = q + 0.5 * float(k) - j - 0.5; b = vec2(b.x * cos(an) - b.y * sin(an), b.x * sin(an) + b.y * cos(an));
				float d = abs(b.y - 0.9 * abs(b.x) + 0.11 + 0.0 * i.x) - 0.105 + 0.16 * abs(b.x);
				d = max(d, abs(b.x) - 0.34);
				float w = smoothstep(px * 1.6, -px * 1.6, d), in_ = smoothstep(px * 1.6, -px * 1.6, d + 0.045);
				vec3 ink = k == 0 ? cream : col * 0.30;
				g = mix(g, ink, w * (k == 0 ? 1.0 : 1.0 - in_));
			}
		}
		g *= 1.0 - 0.45 * smoothstep(0.24, 0.36, e);                   // it lies deeper than the moulding
		g += vec3(0.95, 0.98, 1.0) * gloss * 0.26 * smoothstep(0.012, 0.0, abs(bq.x * 0.5 + bq.y - 0.24) - 0.035) * (1.0 - smoothstep(0.28, 0.34, e));   // the glass over it
		g += col * lit * (0.10 * heat * beat + 0.05 * heat);
		// the moulding: two chrome beads with a coloured groove between them
		float m1 = (e - 0.352) / 0.040, m2 = (e - 0.446) / 0.052;
		vec3 mo = col * 0.30;
		if (abs(m1) < 1.0) mo = chrome(normalize(vec3(rn * m1, sqrt(1.0 - m1 * m1))), col);
		if (abs(m2) < 1.0) mo = chrome(normalize(vec3(rn * m2, sqrt(1.0 - m2 * m2))), col);
		if (e > 0.392 && e < 0.396) mo *= 0.5;
		c = mix(g, mo, smoothstep(0.312 - px * 0.5, 0.312 + px * 0.5, e));
		if (e > 0.497) c *= 0.45;
	}
	c *= 1.0 + 0.08 * piece;
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) {
		float g = fbm(tq * 3.0 + vec2(0.0, -clock * 2.4)) + e * 0.6;
		c = mix(c, mix(vec3(1.0, 0.16, 0.10), vec3(1.0, 0.80, 0.30), smoothstep(0.55, 0.9, g)) * (1.05 + 0.3 * sin(clock * 14.0)), ar * smoothstep(0.40, 0.60, g));
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = c, emi = vec3(0.0);
	block_end(alb, emi, op, on);
	ALBEDO = alb + emi;
}
