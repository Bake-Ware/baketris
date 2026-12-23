shader_type spatial;
render_mode cull_back, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a its place in its piece (block_place)
varying flat float turn;
varying flat vec3 id_;        // its number in the piece, the piece's own number, how shaken it is by what has just landed
varying vec3 op;
varying vec3 on;
varying vec3 wn;
// Marquee signs. A piece is one sign: a chrome lip, a trough with bulbs in it that chase each other round the whole outline, and a
// lit panel with its kind's own picture: 0 arrows that run, 1 a sunburst that turns, 2 stars, 3 waves, 4 lightning, 5 diamonds, 6 targets.
global uniform vec4 gust;     // x a thing has landed (1, going), yz where

void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	vec3 mid = MODEL_MATRIX[3].xyz;
	ivec3 pl = block_place(inst.a);
	float near = gust.x * exp(-0.12 * dot(mid.xy - gust.yz, mid.xy - gust.yz));
	id_ = vec3(float(pl.x), float(pl.z), bk_who == 0 ? near : 0.0);
	turn = morph_glow(mid);
	vec3 v = block_weld(VERTEX, op);
	VERTEX = block_die(morph_shape(v, mid), bn, CUSTOM0, inst.a, mid);
	NORMAL = bn;
	wn = normalize(mat3(MODEL_MATRIX) * bn);
	bk_light.a = CUSTOM1.x * dying;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, wn, step(0.9, piece));
}
float star5(vec2 p, float r) {                     // below 0 inside
	float a = atan(p.x, p.y), s = 6.28318 / 5.0;
	a = abs(mod(a + s * 0.5, s) - s * 0.5);
	vec2 q = vec2(cos(a), sin(a)) * length(p);
	return dot(q - vec2(r, 0.0), normalize(vec2(0.62, 1.0)));
}
void fragment() {
	vec3 col = inst.rgb;
	vec3 n = normalize(wn);
	vec2 p = op.xy, tq = op.xy + bk_org.xy;
	vec3 oq = block_in(op);
	float e = 0.5 - max(abs(oq.x), abs(oq.y));                                  // how far in from the sign's outline
	float px = (fwidth(op.x) + fwidth(op.y)) * 0.6 + 0.0005;
	float T = clock * 1.5 + heat_t * 0.9;
	// the power: it stutters when something lands beside it, and now and then by itself
	float sd = id_.y * 3.7 + float(bk_kind) * 1.9;
	float slot = floor(clock * 17.0);
	float bad = step(0.86, ihash(vec2(floor(clock * 0.45 + sd), sd * 7.0))) * step(ihash(vec2(slot, sd * 13.0)), 0.45) * step(fract(clock * 0.45 + sd), 0.35);
	float hit = step(0.12, id_.z) * step(ihash(vec2(slot, sd * 5.0)), id_.z * 0.95);
	float power = 1.0 - 0.28 * max(bad, hit);          // (never dark: yellow, orange and brown must stay apart)
	vec3 c;
	if (on.z > 0.5) {
		vec3 hi = mix(col, vec3(1.0, 0.98, 0.94), 0.62), lo = bk_kind == 2 || bk_kind == 6 ? vec3(col.r * 0.80, col.g * 0.72, col.b * 0.5) : col * col * 0.42 + col * 0.12;
		// the picture on the panel
		float d = 0.0;                                                               // 1 lit, 0 the ground of it
		if (bk_kind == 0) {
			bool flat_ = bk_has(bk.y, 4) || bk_has(bk.y, 8);
			vec2 q = flat_ ? tq : vec2(tq.y, tq.x), l = flat_ ? p : p.yx;
			float f = fract(q.x * 1.5 - T * 0.55 + abs(l.y) * 1.7);
			d = smoothstep(0.0, 0.03 + px * 2.0, f) * smoothstep(0.52, 0.49 - px * 2.0, f);
		} else if (bk_kind == 1) {
			vec2 q = p - vec2(bk_has(bk.y, 8) ? 0.5 : bk_has(bk.y, 4) ? -0.5 : 0.0, bk_has(bk.y, 1) ? 0.5 : bk_has(bk.y, 2) ? -0.5 : 0.0);
			float a = atan(q.y, q.x) / 6.28318 * 10.0 + T * 0.22, r = length(q);
			float w = abs(fract(a) - 0.5) * 2.0;
			d = smoothstep(-px * 3.0 / max(r, 0.05), px * 3.0 / max(r, 0.05), w - 0.5);
			d = mix(d, 1.0, smoothstep(0.17 + px, 0.17 - px, r));
			d *= 1.0 - smoothstep(0.022 + px, 0.022, abs(r - 0.20));
		} else if (bk_kind == 2) {
			float a = 0.28 * sin(T * 0.7 + id_.x * 1.6);
			vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
			d = smoothstep(px, -px, star5(q, 0.255));
		} else if (bk_kind == 3) {
			float f = fract(tq.y * 3.0 + 0.24 * sin(tq.x * 6.2832 + T * 1.4));
			d = smoothstep(0.0, 0.05 + px * 3.0, f) * smoothstep(0.52, 0.47 - px * 3.0, f);
		} else if (bk_kind == 4) {
			vec2 q = p * vec2(1.0, 1.0);
			float z = q.y > 0.03 ? q.x - q.y * 0.55 + 0.045 : q.x - q.y * 0.55 - 0.045;
			float w = 0.085 * (1.0 - abs(q.y) * 1.9);
			d = smoothstep(px, -px, abs(z) - w - 0.022) * step(abs(q.y), 0.29);
			d = max(d, smoothstep(px, -px, abs(q.y - 0.015) - 0.035) * step(abs(q.x), 0.115));
		} else if (bk_kind == 5) {
			vec2 q = abs(fract(tq * 2.0) - 0.5);
			d = smoothstep(px * 2.0, -px * 2.0, q.x * 1.15 + q.y - 0.36);
		} else {
			float r = length(p);
			d = smoothstep(0.5 - px * 9.0, 0.5 + px * 9.0, abs(fract(r * 5.2 - T * 0.45) - 0.5) * 2.0);
			d = mix(d, 1.0, smoothstep(0.07 + px, 0.07 - px, r));
		}
		float back = exp(-dot(p, p) * 3.6);                                           // the lamps behind it
		vec3 pane = mix(lo + col * 0.34 * back, hi * (0.80 + 0.42 * back), d);
		pane *= (0.86 + 0.10 * heat * 0.5 + 0.16 * beat * (0.3 + 0.35 * heat)) * power;
		pane += 0.05 * smoothstep(0.02, 0.0, abs(fract((tq.x + tq.y) * 0.31 + 0.2) - 0.5) - 0.06);      // the room, in its glass
		// the trough and its bulbs: four a block, only those that lie along the outline
		vec3 tr = mix(vec3(0.020, 0.016, 0.026), col * 0.30, 0.55) * (0.55 + 0.45 * smoothstep(0.05, 0.20, e));
		vec2 b = (floor(p * 4.0) + 0.5) / 4.0;
		vec3 bq = block_in(vec3(b, 0.0));
		float on_ = step(0.30, max(abs(bq.x), abs(bq.y)));
		vec2 bw = b + bk_org.xy;
		bool side = abs(bq.x) > abs(bq.y);
		float way_ = side ? (bq.x > 0.0 ? -bw.y : bw.y) : (bq.y > 0.0 ? bw.x : -bw.x);
		float run = fract(way_ * 4.0 / 3.0 - T * 1.15);
		float lit = mix(0.16, 1.0, smoothstep(0.02, 0.12, run) * smoothstep(0.72, 0.60, run));
		float r = length(p - b);
		vec3 glass = mix(vec3(1.0, 0.86, 0.58), col, 0.30);
		vec3 bulb = glass * (0.22 + 1.15 * lit) * (1.0 - 0.30 * smoothstep(0.02, 0.075, r)) + vec3(1.0, 0.95, 0.85) * smoothstep(0.045, 0.0, r) * lit * 0.55;
		bulb += 0.35 * smoothstep(0.022, 0.012, length(p - b - vec2(-0.022, 0.026)));
		tr += glass * lit * exp(-r * r * 90.0) * 0.55 * on_;
		tr = mix(tr, vec3(0.010), smoothstep(0.086 + px, 0.080, r) * on_ * 0.8);                                                // its socket
		tr = mix(tr, bulb, smoothstep(0.070 + px, 0.070 - px, r) * on_);
		// chrome: a lip outside, a thin line round the panel
		float g = dot(normalize(vec2(dFdx(e), -dFdy(e)) + 1e-5) * vec2(1.0, 1.0), normalize(vec2(0.5, -0.9)));
		vec3 cr = mix(vec3(0.14, 0.12, 0.20), vec3(0.95, 0.93, 1.0), smoothstep(-0.8, 0.9, g + 0.35 * sin(tq.x * 5.0 + tq.y * 7.0)));
		cr = mix(cr, col * 1.1 + 0.08, 0.38);
		c = mix(tr, pane, smoothstep(0.222 - px, 0.222 + px, e));
		c = mix(c, cr, smoothstep(0.052 + px, 0.052 - px, e));
		c = mix(c, cr * 0.9, smoothstep(0.013 + px, 0.013 - px, abs(e - 0.212)));
		c *= 1.0 - 0.45 * smoothstep(0.040, 0.0, abs(e - 0.075) - 0.0) * step(0.052, e);
	} else {
		// its sides: sheet metal, painted, the light of its own bulbs along the edge
		vec2 q = face_uv(op + bk_org, on);
		c = mix(vec3(0.05, 0.045, 0.07), col * 0.55, 0.6) * (0.55 + 0.75 * max(n.y, 0.0) + 0.25 * max(-n.x, 0.0));
		c *= 0.85 + 0.25 * vnoise(vec2(q.x * 3.0, q.y * 30.0));
		c += mix(vec3(1.0, 0.8, 0.5), col, 0.4) * smoothstep(0.05, 0.5, op.z) * 0.38 * power;
		if (bk.y < 0.5) {                                                             // by itself (a blast's): a lamp in every side
			vec2 fq = abs(face_xy(op, on));
			float e2 = 0.5 - max(fq.x, fq.y);
			vec2 g = fract(fq * 4.0) - 0.5;
			c = mix(c, vec3(0.03), step(0.05, e2));
			c = mix(c, vec3(1.0, 0.86, 0.58) * (0.45 + 0.6 * step(0.5, fract(floor(fq.x * 4.0 + fq.y * 4.0) * 0.5 + floor(clock * 6.0) * 0.5))), step(length(g), 0.27) * step(0.05, e2) * step(e2, 0.2));
			c = mix(c, mix(col, vec3(1.0), 0.35 * exp(-dot(fq, fq) * 12.0)), step(0.22, e2));
		}
	}
	if (dying > 0.5) {                                                                // overloaded, then dead: only its edges still arc
		float k = bk2.y;
		c = mix(c, vec3(1.0, 0.95, 0.82) * 1.7, smoothstep(0.14, 0.0, k));
		c *= mix(1.0, 0.16, smoothstep(0.10, 0.22, k));
		float ar = smoothstep(0.05, 0.0, abs(vnoise(op.xy * 5.0 + floor(clock * 24.0) * 3.0) - 0.5));
		c += mix(col, vec3(0.7, 0.9, 1.0), 0.6) * ar * 2.0 * smoothstep(0.75, 0.25, k) * step(0.10, k);
	}
	c += col * piece * 0.08;
	// armed: the piece burns
	float a = armed * step(0.9, piece);
	if (a > 0.0) {
		float edge = block_edge(op);
		float f = fbm(face_uv(op, on) * 3.0 + vec2(sd, -clock * 3.0));
		vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), f) * (1.2 + 1.6 * pow(edge, 2.0)) * (0.8 + 0.3 * sin(clock * 14.0));
		c = mix(c, fire * 0.6, a * (0.35 + 0.45 * f));
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = vec3(0.0), emi = c;
	block_end(alb, emi, op, on);
	ALBEDO = alb + emi;
}
