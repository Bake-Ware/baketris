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
varying flat float page;      // a loose leaf (a clear)
varying vec2 pq;
// Old books, bound to measure: leather with gold tooling along the edge of the whole cover, the leaves to be seen at the foot and at the fore-edge.
// Each of the seven another binding. A clear: the leaves come out and flutter off.
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	plc = block_place(inst.a);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	page = 0.0; pq = vec2(0.0);
	vec3 mid = MODEL_MATRIX[3].xyz;
	vec3 v = block_weld(VERTEX, op);
	if (dying > 0.5) {
		float sd = CUSTOM0.w + mid.x * 1.7 + inst.a * 5.0;
		float r1 = bk_h(sd + 0.13), r2 = bk_h(sd * 1.7 + 0.71), r3 = bk_h(sd * 2.3 + 0.37);
		float k = clamp((bk2.y - 0.16 * r1) / 0.84, 0.0, 1.0), t = k * 1.35;
		vec3 c = CUSTOM0.xyz, q = v - c;
		page = 1.0;
		q.xy *= vec2(3.5, 0.74);                                      // a strip of the block is a leaf
		pq = clamp(q.xy / vec2(0.29, 0.36), vec2(-1.0), vec2(1.0));
		q.xy = pq * vec2(0.29, 0.36);
		q.z = 0.10 * sin(q.x * 6.0 + t * 9.0 + r1 * 6.0) * (1.0 + r2) + sign(q.z) * 0.004;      // it bends in the air
		float open_ = smoothstep(0.0, 0.10, k);
		q *= mix(0.6, 1.0, open_) * (1.0 - smoothstep(0.80, 1.0, k));
		mat3 m = bk_rot(normalize(vec3(r2 - 0.5, 0.9, r3 - 0.5)), (r1 - 0.5) * 9.0 * t + 0.5 * sin(t * 5.0 + r2 * 9.0));
		v = c + m * q;
		v += vec3((r2 - 0.5) * 9.0 * (1.0 - exp(-t * 2.2)) + 0.5 * sin(t * 6.0 + r1 * 9.0) * k, (3.0 + 8.5 * r3) * (1.0 - exp(-t * 2.0)) - 2.6 * t * t, 0.5 + 3.4 * r1 * k);
		bn = normalize(m * vec3(-0.6 * cos(q.x * 6.0 + t * 9.0 + r1 * 6.0), 0.0, 1.0));
	}
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	bk_light.a = 0.0;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}
float ln(float d, float w, float px) { return smoothstep(w + px * 0.6, max(w - px * 0.6, 0.0), abs(d)); }
float st(vec2 p, float r, float n) { float k = abs(fract(atan(p.x, p.y) * n / 6.2832 + 0.5) * 2.0 - 1.0); return length(p) - r * mix(0.40, 1.0, pow(k, 1.6)); }
// what is tooled in gold on it; 1 where gold lies
float tool(vec2 p, vec2 tq, float px, vec2 c4) {
	if (bk_kind == 0) {                                                   // I: a spine: raised bands, a title on a label in the second field
		bool up = bk_has(bk.y, 1) || bk_has(bk.y, 2) || bk.y < 0.5;
		float s = up ? p.x : p.y, u = up ? p.y : p.x;
		float g = ln(abs(u) - 0.385, 0.014, px);
		if (plc.x == 1) { float w = step(0.35, vnoise(vec2(s * 26.0, floor(u * 9.0) * 3.0 + float(plc.z) * 7.0))) * step(abs(s), 0.22) * step(abs(fract(u * 9.0) - 0.5), 0.26) * step(abs(u), 0.22); g = max(g, w); }
		else { g = max(g, smoothstep(px, -px, st(vec2(s, u), 0.17, 4.0))); g = max(g, ln(length(p) - 0.21, 0.012, px)); }
		return g;
	}
	if (bk_kind == 1) {                                                   // O: a sun over the whole cover
		float r = length(c4), a = atan(c4.y, c4.x), sc = bk.y > 0.5 ? 1.0 : 0.5;
		float d = r - sc * (0.30 + 0.24 * pow(abs(cos(a * 8.0)), 3.0));
		return max(ln(r - 0.27 * sc, 0.014, px), max(smoothstep(px, -px, d) * step(0.33 * sc, r), max(ln(r - 0.64 * sc, 0.012, px), smoothstep(px, -px, st(c4, 0.20 * sc, 6.0)))));
	}
	if (bk_kind == 2) {                                                   // T: a moon and stars
		float g = 0.0;
		if (plc.x == 1) { float m = max(length(p) - 0.23, 0.19 - length(p - vec2(0.10, 0.05))); g = smoothstep(px, -px, m); g = max(g, smoothstep(px, -px, st(p - vec2(0.13, 0.05), 0.09, 5.0))); }
		else { g = smoothstep(px, -px, st(p, 0.19, 5.0)); g = max(g, smoothstep(px, -px, length(abs(p) - 0.20) - 0.022)); }
		return g;
	}
	if (bk_kind == 3) {                                                   // S: fishes' scales
		vec2 q = tq * vec2(3.0, 4.2); q.x += 0.5 * mod(floor(q.y), 2.0); vec2 f = vec2(fract(q.x) - 0.5, fract(q.y));
		return max(ln(length(f * vec2(1.0, 0.75)) - 0.46, 0.045, px * 3.2) * step(0.0, f.y), smoothstep(0.075, 0.03, length(f - vec2(0.0, 0.28))));
	}
	if (bk_kind == 4) return 0.0;                                         // Z: marbled paper instead
	if (bk_kind == 5) {                                                   // J: a tendril with leaves
		bool up = bk_has(bk.y, 1) || bk_has(bk.y, 2);
		float s = up ? p.x : p.y, u = up ? tq.y : tq.x, w = 0.13 * sin(u * 6.2832);
		float g = ln(s - w, 0.016, px); float k = floor(u * 4.0), f = fract(u * 4.0) - 0.5, sg = mod(k, 2.0) > 0.5 ? 1.0 : -1.0;
		vec2 l = vec2(f / 4.0, (s - w) * sg - 0.075); l = vec2(l.x * 0.8 + l.y * 0.6, l.y * 0.8 - l.x * 0.6); float d = length(l * vec2(1.0, 2.1)) - 0.085;
		return max(g, smoothstep(px, -px, d));
	}
	vec2 q = vec2(tq.x + tq.y, tq.x - tq.y) * 2.0, f = abs(fract(q) - 0.5);      // L: a trellis, a lily in each field
	return max(ln(0.5 - max(f.x, f.y), 0.030, px * 2.0), smoothstep(px * 2.0, -px * 2.0, st(vec2(fract(q.x) - 0.5 + fract(q.y) - 0.5, fract(q.x) - fract(q.y)) * 0.7, 0.20, 4.0)));
}
void fragment() {
	vec3 col = inst.rgb;
	float px = fwidth(op.x) + fwidth(op.y);
	vec2 tq = op.xy + bk_org.xy;
	vec3 paper = vec3(0.90, 0.80, 0.60), gold = vec3(1.0, 0.74, 0.28);
	vec3 c;
	if (page > 0.5) {
		c = paper * (0.80 + 0.22 * (FRONT_FACING ? 1.0 : 0.55));
		float l = fract(pq.y * 6.5), row = floor(pq.y * 6.5), pw = fwidth(pq.x) * 3.0;
		c = mix(c, vec3(0.16, 0.10, 0.07), step(abs(l - 0.5), 0.17) * step(abs(pq.x), 0.74 - 0.5 * step(ihash(vec2(row, 4.0)), 0.25) * step(0.0, pq.x)) * step(abs(pq.y), 0.80) * step(0.30, vnoise(vec2(pq.x * 13.0, row * 5.0))) * 0.75 * (1.0 - smoothstep(0.2, 0.6, pw)));
		c = mix(c, col, step(0.62, pq.y) * step(pq.x, -0.42) * step(pq.y, 0.88) * step(-0.76, pq.x));                  // a coloured initial
		c *= 0.82 + 0.25 * pq.x * 0.5;
	} else {
		vec3 bq = block_in(op);
		vec2 a = abs(bq.xy);
		const float K = 0.445;
		float e = min(a.x, a.y) > K ? K + length(a - K) : max(a.x, a.y);
		if (abs(on.z) < 0.55) {                                          // a side: the boards, and between them the leaves
			float zz = op.z * 2.0; bool leaves = on.x > 0.3 || on.y < -0.3;
			c = leaves && abs(zz) < 0.70 ? paper * (0.60 + 0.30 * step(0.5, fract(zz * 9.0 + 0.2 * vnoise(tq * 9.0)))) : col * 0.50;
			c *= on.y > 0.3 ? 1.0 : (on.y < -0.3 ? 0.55 : 0.75);
		} else {
			// the leaves show at the right and at the foot, where the cover ends before the block does
			vec2 s = bq.xy;
			bool fore = s.x > 0.0 && a.x >= a.y, foot = s.y < 0.0 && a.y > a.x;
			float cover = 0.482 - (fore || foot ? 0.075 : 0.0);
			vec3 l = normalize(vec3(-0.45, 0.72, 0.52));
			float grain = vnoise(tq * 24.0) * 0.6 + vnoise(tq * 51.0) * 0.4;
			vec3 n = normalize(vec3((vnoise(tq * 24.0 + vec2(0.4, 0.0)) - vnoise(tq * 24.0)) * 0.16, (vnoise(tq * 24.0 + vec2(0.0, 0.4)) - vnoise(tq * 24.0)) * 0.16, 1.0));
			vec2 dirn = a.x > a.y ? vec2(sign(s.x), 0.0) : vec2(0.0, sign(s.y));
			float bev = smoothstep(cover - 0.055, cover, e);
			n = normalize(n + vec3(dirn * bev * 1.1, 0.0));
			vec3 lea = col;
			if (bk_kind == 4) {                                             // Z: marbled paper between leather corners
				float w = tq.y * 5.0 + 1.4 * sin(tq.x * 4.0 + 1.6 * sin(tq.y * 3.0)) + 2.2 * vnoise(tq * 2.6);
				float m = fract(w * 0.8); float band = floor(w * 0.8);
				vec3 mc = ihash(vec2(band, 2.0)) < 0.4 ? mix(col, paper, 0.55) : (ihash(vec2(band, 2.0)) < 0.7 ? col * 0.45 : col * 1.15);
				mc = mix(mc, gold * 0.8, ln(m - 0.5, 0.06, px * 5.0));
				lea = mix(mc, col * 0.62, step(0.62, a.x + a.y));
			}
			if (bk_kind == 0) {                                             // I: rounded like a spine, with raised bands
				bool up = bk_has(bk.y, 1) || bk_has(bk.y, 2) || bk.y < 0.5; float sx = up ? op.x : op.y, u = up ? op.y : op.x;
				n = normalize(n + (up ? vec3(sx * 1.7, 0.0, 0.0) : vec3(0.0, sx * 1.7, 0.0)));
				float bd = (0.5 - abs(u)) / 0.075; if (bd < 1.0) n = normalize(n + (up ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)) * (sign(-u)) * (bd - 0.2) * 1.1);
				if (plc.x == 1 && abs(u) < 0.30) lea = mix(vec3(0.13, 0.03, 0.03), col * 0.25, 0.4);
			}
			float lam = max(dot(n, l), 0.0);
			lea = mix(lea * 0.74, lea * lea * 0.9 + lea * 0.18, 0.40);                    // (leather is darker than the gold)
			c = lea * (0.92 + 0.14 * grain) * (0.34 + 1.02 * lam);
			c += vec3(1.0, 0.85, 0.65) * pow(max(dot(n, normalize(vec3(-0.30, 0.55, 0.80))), 0.0), 26.0) * 0.16;
			// gold: along the edge, a double line; and what the binding has
			vec2 c4 = op.xy - vec2(bk_has(bk.y, 8) ? 0.5 : (bk_has(bk.y, 4) ? -0.5 : 0.0), bk_has(bk.y, 1) ? 0.5 : (bk_has(bk.y, 2) ? -0.5 : 0.0));
			float in_ = e + (fore || foot ? 0.0 : -0.06);
			float g = bk_kind == 0 ? tool(op.xy, tq, px, c4) : max(ln(in_ - 0.352, 0.013, px), tool(op.xy, tq, px, c4) * step(in_, 0.325));
			if (bk_kind != 0 && min(a.x, a.y) > 0.24) g = max(g, smoothstep(px, -px, length(a - 0.335) - 0.055));      // corner pieces
			float sheen = 0.52 + 0.70 * pow(max(sin((tq.x - tq.y) * 1.1 + 0.6), 0.0), 3.0) + 0.55 * (vnoise(tq * 30.0) - 0.5);
			float rot = fract((tq.x + tq.y * 0.6 + bk_org.x * 0.1) * 0.07 - clock * 0.10 - heat_t * 0.05);
			sheen += 1.1 * smoothstep(0.06, 0.0, abs(rot - 0.5)) + 0.18 * heat * beat;            // now and then the lamplight runs over it
			c = mix(c, gold * sheen, g * 0.94);
			c *= 1.0 - 0.35 * smoothstep(0.03, 0.0, abs(e - 0.405)) * (1.0 - g) * (bk_kind == 0 ? 0.0 : 1.0);     // the hinge's groove
			if (e > cover) {                                                // past the cover
				float d = e - cover, u = fore ? tq.y : tq.x;
				if (fore || foot) { c = paper * (0.52 + 0.40 * step(0.45, fract(d * 52.0 + 0.4 * vnoise(vec2(u * 5.0, 1.0))))) * (fore ? 0.95 : 0.72); c *= 0.45 + 0.55 * smoothstep(0.0, 0.03, d); }
				else c *= 0.4;
			}
		}
	}
	c *= 1.0 + 0.12 * piece;
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) {
		float g = fbm(tq * 3.0 + vec2(0.0, -clock * 2.4)) + block_rim(op, on) * 0.6;
		c = mix(c, mix(vec3(1.0, 0.20, 0.03), vec3(1.0, 0.76, 0.26), smoothstep(0.55, 0.9, g)) * (1.05 + 0.3 * sin(clock * 14.0)), ar * smoothstep(0.42, 0.60, g));
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = c, emi = vec3(0.0);
	block_end(alb, emi, page > 0.5 ? vec3(0.0) : op, on);
	ALBEDO = alb + emi;
}
