shader_type spatial;
render_mode cull_disabled, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a its place in its piece
varying flat float turn;
varying flat ivec3 plc;
varying vec3 op;
varying vec3 on;
varying flat float flat_;     // how far it has been unfolded (a clear)
varying float bend;
// Folded paper: every piece one sheet of washi, creased sharp; each of the seven another fold and another old pattern printed on it. Light
// falls on the facets, each in one even tone, the creases catch it. A clear unfolds them: flat squares with their creases still in them, that float off.
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	plc = block_place(inst.a);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	flat_ = 0.0;
	bend = 0.0;
	vec3 mid = MODEL_MATRIX[3].xyz;
	vec3 v = block_weld(VERTEX, op);
	if (dying > 0.5) {
		float s = bk_h(inst.a * 3.0 + mid.x * 0.31 + 0.2), s2 = bk_h(inst.a * 7.0 + mid.x * 0.17 + 0.6);
		float k = clamp((bk2.y - 0.05 - 0.10 * s) / 0.80, 0.0, 1.0), t = k * 1.4;
		float un = smoothstep(0.0, 0.22, k);
		flat_ = un;
		v.z = mix(v.z, (v.z > 0.0 ? 0.004 : -0.004) , un);
		v.xy *= 1.0 + 0.42 * un;
		float fold = 0.55 * sin(t * 5.0 + s * 9.0) * un;                       // it swings on its middle crease as it floats
		v.z += abs(v.x) * fold;
		bend = sign(v.x) * fold;
		v *= 1.0 - smoothstep(0.80, 1.0, k);
		float a = (s - 0.5) * 3.4 * t, b = (0.4 + 1.1 * s2) * sin(t * 3.2 + s * 6.0) * smoothstep(0.0, 0.3, k);
		v = vec3(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a), v.z);
		v = vec3(v.x, v.y * cos(b) - v.z * sin(b), v.y * sin(b) + v.z * cos(b));
		v += vec3(1.3 * sin(t * 2.6 + s * 6.0) * k + (s2 - 0.5) * 3.0 * k, (1.2 + 5.5 * s) * k * k + 0.9 * k, 0.9 * un + 2.2 * k);
	}
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	bk_light.a = 0.0;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}
float ln(float d, float w, float px) { return smoothstep(w + px * 0.5, max(w - px * 0.5, 0.0), abs(d)); }
// the prints: 1 where the ink is
float wash(int k, vec2 p, float px) {
	if (k == 0) {                                                   // waves over waves
		vec2 q = p * vec2(3.0, 6.0); float best = 0.0;
		for (int i = 1; i >= -1; i--) {
			float r = floor(q.y) + float(i);
			vec2 c = vec2(floor(q.x + 0.5 * mod(r, 2.0)) + 0.5 - 0.5 * mod(r, 2.0), r);
			float d = length((q - c) * vec2(1.0, 0.5)) * 2.0;
			if (d < 1.0) { best = ln(fract(d * 3.0) - 0.5, 0.17, px * 14.0); }
		}
		return best;
	}
	if (k == 1) {                                                   // the seven treasures: circles through each other's middles
		vec2 q = p * 3.0, a = fract(q) - 0.5, b = fract(q + 0.5) - 0.5;
		return max(ln(length(a) - 0.5, 0.045, px * 3.0), ln(length(b) - 0.5, 0.045, px * 3.0));
	}
	if (k == 2) {                                                   // hemp leaves
		vec2 q = p * vec2(2.4, 1.386); vec2 a = mod(q, vec2(1.0, 1.0)) - 0.5, b = mod(q + 0.5, vec2(1.0, 1.0)) - 0.5;
		vec2 g = dot(a, a * vec2(1.0, 3.0)) < dot(b, b * vec2(1.0, 3.0)) ? a : b; g.y *= 1.732;
		float an = atan(g.y, g.x), s = mod(an + 0.5236, 1.0472) - 0.5236, r = length(g);
		vec2 h = vec2(cos(s), abs(sin(s))) * r;
		return max(ln(h.y, 0.022, px * 2.4), max(ln(h.x - 0.5, 0.022, px * 2.4), ln(h.y - (0.5 - h.x) * 0.577 , 0.018, px * 2.4) * step(h.x, 0.5)) * step(0.05, r));
	}
	if (k == 3) {                                                   // arrow feathers
		vec2 q = p * vec2(5.0, 2.4); float c = floor(q.x), x = fract(q.x) - 0.5;
		float y = q.y + abs(x) * 0.9 * (mod(c, 2.0) > 0.5 ? 1.0 : -1.0);
		return smoothstep(-px * 3.0, px * 3.0, abs(fract(y) - 0.5) - 0.25) * (1.0 - ln(x, 0.05, px * 5.0));
	}
	if (k == 4) { vec2 q = p * 3.2 * mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)); vec2 a = abs(fract(q) - 0.5); float d = max(a.x, a.y); return max(ln(d - 0.46, 0.035, px * 3.2), ln(d - 0.24, 0.035, px * 3.2)); }      // squares in squares
	if (k == 5) {                                                   // small blossoms, here and there
		vec2 q = p * 2.6; q.x += 0.5 * mod(floor(q.y), 2.0); vec2 f = fract(q) - 0.5; float an = atan(f.y, f.x), r = length(f);
		return smoothstep(px * 2.6, -px * 2.6, r - 0.20 - 0.09 * abs(cos(an * 2.5))) * (1.0 - smoothstep(px * 2.6, -px * 2.6, r - 0.055));
	}
	vec2 q = p * vec2(2.0, 5.2); float x = fract(q.x) - 0.5; return ln(fract(q.y + 0.6 * smoothstep(-0.5, 0.5, x) + 0.0) - 0.5, 0.10, px * 5.2) * 0.9;      // slanting hail
}
// which way the facet here leans; z 1: the sheet's white back; w how near a crease
vec4 fold(vec2 p, float px) {
	vec3 bq = block_in(vec3(p, 0.5));
	vec2 a = abs(bq.xy);
	float cr = 9.0, back_ = 0.0; vec2 n = vec2(0.0);
	float rim = max(a.x, a.y);
	const float R = 0.335;
	if (rim > R) {                                                  // the edge is folded down, mitred at the corners
		n = a.x > a.y ? vec2(sign(bq.x), 0.0) : vec2(0.0, sign(bq.y));
		n *= 1.25;
		cr = min(rim - R, abs(a.x - a.y) * 0.7071 + (min(a.x, a.y) > R - 0.02 ? 0.0 : 9.0));
		return vec4(n, 0.0, cr);
	}
	cr = R - rim;
	bool up = bk_has(bk.y, 1) || bk_has(bk.y, 2);
	if (bk_kind == 0) {                                             // I: a fan of pleats
		float s = up || bk.y < 0.5 ? p.y : p.x;
		float f = fract(s * 4.0 + 0.25);
		float g = f < 0.65 ? 1.0 : -1.6;
		n = (up || bk.y < 0.5 ? vec2(0.0, 1.0) : vec2(1.0, 0.0)) * -0.42 * g;
		cr = min(cr, min(min(f, 1.0 - f), abs(f - 0.65)) / 4.0);
	} else if (bk_kind == 1) {                                      // O: four corners brought to the middle, their tips turned back
		vec2 s = sign(p);
		bool whole = bk_has(bk.y, s.x > 0.0 ? 8 : 4) && bk_has(bk.y, s.y > 0.0 ? 1 : 2);
		vec2 c = whole ? p - s * 0.5 : p;
		vec2 ac = abs(c);
		// (from the middle of the four)
		vec2 cc = p - vec2(bk_has(bk.y, 8) ? 0.5 : (bk_has(bk.y, 4) ? -0.5 : 0.0), bk_has(bk.y, 1) ? 0.5 : (bk_has(bk.y, 2) ? -0.5 : 0.0));
		ac = abs(cc);
		float d = ac.x + ac.y;
		float K = bk.y > 0.5 ? 0.40 : 0.20;
		n = (ac.x > ac.y ? vec2(sign(cc.x), 0.0) : vec2(0.0, sign(cc.y))) * -0.40;
		cr = min(cr, abs(ac.x - ac.y) * 0.7071);
		if (d < K) { back_ = 1.0; n = sign(cc) * 0.30; cr = min(min(ac.x, ac.y), (K - d) * 0.7071); }
		else cr = min(cr, (d - K) * 0.7071);
	} else if (bk_kind == 5 || bk_kind == 6) {                      // J, L: a corner of each square turned over: J all one way, L in turn
		float s = bk_kind == 5 ? 1.0 : (mod(floor(bk_org.x) + floor(bk_org.y), 2.0) > 0.5 ? 1.0 : -1.0);
		vec2 q = vec2(p.x * s, p.y);
		float d = (q.x + q.y) * 0.7071;
		if (bk_kind == 5) {
			back_ = step(0.0, d) * step(0.10, d);
			n = d > 0.0 ? vec2(s, 1.0) * 0.32 : vec2(-s, -1.0) * 0.16;
			cr = min(abs(d), abs(d - 0.10));
			if (d > 0.0 && d < 0.10) n = vec2(s, 1.0) * -0.25;
		} else {
			float f = abs(d) - 0.13;
			n = vec2(s, 1.0) * (abs(d) < 0.13 ? 0.0 : sign(d) * 0.38);
			cr = min(abs(f), cr);
		}
	} else {                                                        // T, S, Z: a ridge along the whole piece, mitred where it turns
		float d = 9.0; vec2 m = vec2(0.0);
		if (bk_has(bk.y, 8) && p.x > 0.0) { d = abs(p.y); m = vec2(0.0, sign(p.y)); }
		if (bk_has(bk.y, 4) && p.x < 0.0 && abs(p.y) < d) { d = abs(p.y); m = vec2(0.0, sign(p.y)); }
		if (bk_has(bk.y, 1) && p.y > 0.0 && abs(p.x) < d) { d = abs(p.x); m = vec2(sign(p.x), 0.0); }
		if (bk_has(bk.y, 2) && p.y < 0.0 && abs(p.x) < d) { d = abs(p.x); m = vec2(sign(p.x), 0.0); }
		if (d > 8.0) { m = abs(p.x) > abs(p.y) ? vec2(sign(p.x), 0.0) : vec2(0.0, sign(p.y)); d = abs(abs(p.x) - abs(p.y)); }
		n = m * 0.42;
		cr = min(cr, min(d, abs(abs(p.x) - abs(p.y)) * 0.7071 + (length(p) < 0.0 ? 9.0 : 0.0)));
		if (bk_kind != 2) {                                         // S, Z: a gusset at every second seam, white
			vec2 g = abs(vec2(abs(p.x) - 0.5, p.y));
			if (bk_has(bk.y, p.x > 0.0 ? 8 : 4) && g.x + g.y < 0.23) { back_ = 1.0; n = vec2(0.0, sign(p.y)) * 0.18; cr = min(g.y, (0.23 - g.x - g.y) * 0.7071); }
		} else {
			float r = max(abs(p.x), abs(p.y));                      // T: a small square stands on each crossing
			if (r < 0.15) { back_ = 1.0; n = abs(p.x) > abs(p.y) ? vec2(sign(p.x), 0.0) * 0.4 : vec2(0.0, sign(p.y)) * 0.4; cr = min(0.15 - r, abs(abs(p.x) - abs(p.y)) * 0.7071); }
			else cr = min(cr, r - 0.15);
		}
	}
	return vec4(n, back_, max(cr, 0.0));
}
void fragment() {
	vec3 col = inst.rgb;
	float px = fwidth(op.x) + fwidth(op.y);
	vec2 tq = op.xy + bk_org.xy;
	vec4 f = fold(op.xy, px);
	vec3 n = normalize(vec3(f.xy * (1.0 - flat_) + vec2(bend * 0.8, 0.0), 1.0));
	bool side_ = abs(on.z) < 0.6 && flat_ < 0.1;
	if (side_) n = normalize(vec3(on.xy, 0.5));
	vec3 white = vec3(0.90, 0.86, 0.77);
	float fine = 1.0 - smoothstep(0.05, 0.11, px);
	float pr = wash(bk_kind, tq, px);
	vec3 front = mix(col, mix(col, white, 0.42), pr * (0.35 + 0.35 * fine));
	front = mix(front, vec3(0.80, 0.56, 0.20), step(0.982, ihash(floor(tq * 21.0))) * fine * 0.9);      // flecks of gold
	if (side_) { front = mix(col, white, 0.10); f.z = 0.0; f.w = 9.0; }
	vec3 c = mix(front, mix(white, col, 0.13), f.z);
	if (dying > 0.5 && !FRONT_FACING) c = mix(white, col, 0.10);
	float fib = vnoise(tq * vec2(30.0, 7.0) + 3.0) * 0.5 + vnoise(tq * vec2(9.0, 38.0)) * 0.5;
	c *= 0.95 + 0.10 * fib;
	float lam = dot(n, normalize(vec3(-0.52, 0.66, 0.54)));
	c *= 0.52 + 0.74 * smoothstep(-0.25, 1.0, lam);                                       // one tone to a facet
	c *= 1.0 - 0.34 * smoothstep(0.075, 0.0, f.w) * step(lam, 0.52) * (1.0 - 0.5 * flat_);   // darker into the fold on the side away from the light
	c += vec3(1.0, 0.97, 0.90) * smoothstep(0.012 + px * 0.6, 0.0, f.w) * 0.20;             // and the crease itself
	vec3 bq = block_in(op);
	float rim = max(abs(bq.x), abs(bq.y));
	c = mix(c, white * 1.02, smoothstep(0.478 - px * 0.4, 0.486, rim) * 0.65 * (side_ ? 0.4 : 1.0));          // the paper's cut edge
	c *= 1.0 + 0.03 * heat * beat + 0.06 * piece;
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) {                                                                        // it chars from the edges
		float g = fbm(tq * 3.0 + vec2(0.0, -clock * 2.4)) + rim * 0.6;
		c = mix(c, mix(vec3(0.95, 0.20, 0.03), vec3(1.0, 0.72, 0.24), smoothstep(0.55, 0.9, g)) * (1.0 + 0.3 * sin(clock * 14.0)), ar * smoothstep(0.45, 0.62, g));
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = c, emi = vec3(0.0);
	block_end(alb, emi, op, on);
	ALBEDO = alb + emi;
}
