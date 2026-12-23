shader_type spatial;
render_mode cull_back, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a its place in its piece (block_place)
varying flat float turn;
varying flat vec3 at_;        // its number in the piece from the head on, the piece's own number, a seed
varying vec3 op;
varying vec3 on;
varying vec3 wn;
// The wash. Each kind is a thing of its own: 0 a ribbed scarf with a fringe, 1 jeans with a pocket, 2 a T-shirt (its arms are sleeves), 3 a
// checked cloth, 4 a cable-knit jumper, 5 a sock with diamonds, 6 a sock with rings: cuff, heel and toe where they belong.
global uniform vec4 gust;     // x a thing has landed (1, going), yz where

float puff(vec2 w) { return vnoise(w * 1.6 + 5.0) * 0.7 + vnoise(w * 3.7 + 1.0) * 0.3; }
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	vec3 mid = MODEL_MATRIX[3].xyz;
	ivec3 pl = block_place(inst.a);
	at_ = vec3(float(pl.x), float(pl.z), bk_h(float(pl.z) * 0.37 + float(bk_kind) * 0.11 + 0.2));
	vec3 v = block_weld(VERTEX, op);
	vec3 w = op + bk_org;
	// soft: it bulges, its outline sags a little, and what lands beside it goes through it as a wave
	float d = length(mid.xy + op.xy - gust.yz);
	float wave = gust.x * exp(-d * 0.55) * sin(d * 4.0 - (1.0 - gust.x) * 22.0);
	v.z += (puff(w.xy) - 0.45) * 0.20 * smoothstep(-0.1, 0.4, op.z) + wave * 0.10;
	if (bk_who < 2 && dying < 0.5) {
		float wall = bk_who == 1 ? 1.0 : smoothstep(5.02, 4.8, abs(mid.x + op.x)) * smoothstep(-0.02, 0.15, mid.y + op.y);
		v.xy += (vec2(vnoise(w.xy * 2.1 + 3.0), vnoise(w.yx * 2.1 + 17.0)) - 0.5) * 0.085 * wall;
		if (bk_who == 1) v.x += 0.030 * sin(clock * 5.0 + w.y * 3.0) * smoothstep(0.3, -0.5, op.y);
	}
	if (dying > 0.5) {
		// the whole row goes round as behind a dryer's glass, faster and faster, and is flung out
		float k = bk2.y, T = k * die_b.z;
		float r0 = abs(mid.x), s0 = mid.x < 0.0 ? 3.14159 : 0.0;
		float up = smoothstep(0.0, 0.25, k);
		float an = s0 + 21.0 * k * k * (1.12 - 0.045 * r0) + (r0 - 2.5) * 0.55 * up;
		float r = mix(r0, 2.1 + 0.42 * r0, up) + 26.0 * pow(max(k - 0.66, 0.0), 1.5);
		vec3 to = vec3(cos(an) * r, sin(an) * r * mix(0.15, 0.92, up), 3.2 * up);
		float tum = an * 1.5 + at_.z * 6.0;
		vec3 ax = normalize(vec3(sin(at_.z * 40.0), 0.6, cos(at_.z * 23.0)));
		mat3 m = bk_rot(ax, tum * up);
		v.z += 0.22 * sin(v.x * 5.0 + k * 40.0) * up;                              // it flaps
		v.y += 0.14 * sin(v.x * 4.0 + k * 33.0 + 1.0) * up;
		v = m * (v * (1.0 - smoothstep(0.80, 1.0, k)) * mix(1.0, 1.12, up)) + to - vec3(mid.x, 0.0, 0.0);
		bn = m * bn;
	}
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	wn = normalize(mat3(MODEL_MATRIX) * bn);
	bk_light.a = CUSTOM1.x * dying;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, wn, step(0.9, piece));
}
// knitted, right side out: rows of Vs. x how light, y how high
vec2 knit(vec2 p, float n, float far) {
	vec2 g = p * vec2(n, n * 0.95);
	float x = fract(g.x) - 0.5, v = fract(g.y - abs(x) * 1.1);
	float h = sin(3.1416 * v) * smoothstep(0.52, 0.34, abs(x)) * smoothstep(0.0, 0.10, abs(x));
	return mix(vec2(0.60 + 0.55 * h, h), vec2(0.90, 0.5), far);
}
float dash(float along, float n) { return smoothstep(0.62, 0.50, abs(fract(along * n) - 0.5) * 2.0); }
void fragment() {
	vec3 col = inst.rgb;
	vec3 n = normalize(wn);
	vec2 p = face_xy(op, on), tq = face_uv(op + bk_org, on);
	bool front = on.z > 0.5;
	vec3 oq = block_in(op);
	float rim = max(abs(oq.x), abs(oq.y)), e = 0.5 - rim;
	float px = fwidth(tq.x) + fwidth(tq.y);
	float far = smoothstep(0.035, 0.085, px);
	vec3 cream = vec3(0.98, 0.93, 0.80), pale = mix(col, vec3(1.0, 0.98, 0.94), 0.72), dark = col * col * 0.65 + col * 0.10;
	bool wu = bk_has(bk.y, 1), wd = bk_has(bk.y, 2), wl = bk_has(bk.y, 4), wr = bk_has(bk.y, 8);
	int welds = int(wu) + int(wd) + int(wl) + int(wr);
	bool upright = wu || wd;
	// an end: how far out along it (-0.5 where it joins, 0.5 where it stops), and across it
	vec2 out_ = welds == 1 ? vec2(wl ? 1.0 : wr ? -1.0 : 0.0, wd ? 1.0 : wu ? -1.0 : 0.0) : vec2(0.0);
	float u = dot(op.xy, out_), across = dot(op.xy, vec2(-out_.y, out_.x));
	vec3 c = col;
	float bump = 0.5;
	vec2 lean = vec2(0.0);                                       // what is on it that stands up
	if (bk_kind == 0) {                                          // a scarf: ribs along it, broad stripes, a fringe at both ends
		vec2 q = (wl || wr) ? tq.yx : tq;
		vec2 k = knit(q, 7.0, far);
		float st = fract(q.y * 1.0 + 0.25), rib = 0.5 + 0.5 * cos(q.x * 6.2832 * 3.0);
		c = mix(col, cream, smoothstep(0.02, 0.0, abs(st - 0.5) - 0.13));
		c = mix(c, dark, smoothstep(0.02, 0.0, abs(abs(st - 0.5) - 0.20) - 0.025));
		c *= k.x * (0.80 + 0.30 * rib);
		if (welds == 1 && front && u > 0.22) {
			float th = abs(fract(across * 7.0 + 0.15 * sin(u * 20.0 + floor(across * 7.0) * 3.0)) - 0.5);
			vec3 fr = mix(cream, col, step(0.5, fract(floor(across * 7.0) * 0.5))) * (1.15 - 1.3 * th);
			c = mix(c, mix(fr, dark * 0.12, smoothstep(0.30, 0.42, th)), smoothstep(0.24, 0.26, u));
			c *= 1.0 - 0.45 * smoothstep(0.03, 0.0, abs(u - 0.245));
		}
	} else if (bk_kind == 1) {                                   // denim: a twill, worn at its seams, a pocket sewn on with orange thread
		float tw = 0.5 + 0.5 * sin((tq.x + tq.y) * 6.2832 * 11.0);
		float sl = vnoise(vec2(tq.x * 26.0, tq.y * 3.0)), worn = vnoise(tq * 1.8 + 3.0);
		c = mix(col * 0.60, mix(col, vec3(0.80, 0.90, 1.0), 0.40), mix(tw, 0.5, far) * 0.45 + sl * 0.35 + worn * 0.20);
		vec3 thr = vec3(1.0, 0.56, 0.12);
		if (front) {
			c = mix(c, mix(col, vec3(0.9, 0.96, 1.0), 0.6), smoothstep(0.10, 0.02, e) * 0.55);
			vec2 q = p - vec2(wr ? 0.5 : wl ? -0.5 : 0.0, wu ? 0.5 : wd ? -0.5 : 0.0);                         // the middle of the four
			if (welds == 2) {
				float bot = -0.50 + 0.36 * abs(q.x);
				float pd = max(max(abs(q.x) - 0.60, q.y - 0.56), bot - q.y - 0.12);
				c *= 1.0 - 0.45 * smoothstep(0.07, 0.0, pd) * step(0.0, pd);
				c = mix(c, c * 1.18, step(pd, 0.0));
				float ed = -pd, al = abs(q.x) > 0.52 ? q.y : q.x;
				float s1 = smoothstep(0.016 + px * 0.5, 0.010, min(abs(ed - 0.045), abs(ed - 0.095))) * dash(al, 9.0) * step(pd, 0.0);
				s1 = max(s1, smoothstep(0.016 + px * 0.5, 0.010, min(abs(q.y - 0.42), abs(q.y - 0.36))) * dash(q.x, 9.0) * step(pd, -0.05));
				float bow = q.y - 0.02 - 0.16 * cos(q.x * 7.0) * step(abs(q.x), 0.5);
				s1 = max(s1, smoothstep(0.016 + px * 0.5, 0.010, min(abs(bow), abs(bow + 0.06))) * dash(q.x, 9.0) * step(abs(q.x), 0.50));
				c = mix(c, thr, s1);
				float rv = length(vec2(abs(q.x) - 0.535, q.y - 0.485));
				c = mix(c, vec3(0.95, 0.52, 0.24) * (0.75 + 0.6 * smoothstep(0.05, -0.05, q.y - 0.485 + (abs(q.x) - 0.535))) , smoothstep(0.050 + px, 0.050 - px, rv));
			} else c = mix(c, thr, smoothstep(0.018 + px * 0.5, 0.010, abs(e - 0.12)) * dash(abs(oq.x) > abs(oq.y) ? tq.y : tq.x, 8.0));
		}
	} else if (bk_kind == 2) {                                   // a T-shirt: jersey, a ribbed neck, hems, something printed on its front
		float jr = 0.5 + 0.5 * sin(tq.x * 6.2832 * 16.0);
		c = col * (0.90 + 0.14 * mix(jr, 0.5, far));
		if (front && welds == 3) {
			vec2 nd = vec2(!wl ? -1.0 : !wr ? 1.0 : 0.0, !wd ? -1.0 : !wu ? 1.0 : 0.0);        // the neck is across from the body
			vec2 q = vec2(dot(p, vec2(nd.y, -nd.x)), dot(p, nd));
			float r = length((q - vec2(0.0, 0.52)) * vec2(1.0, 1.25));
			c = mix(c, pale * (0.80 + 0.25 * step(0.5, fract(atan(q.x, 0.6 - q.y) * 9.0))), smoothstep(px, -px, r - 0.33));
			c = mix(c, dark * 0.30, smoothstep(px, -px, r - 0.235) * step(q.y, 0.47));
			c *= 1.0 - 0.35 * smoothstep(0.05, 0.0, abs(r - 0.345));
			vec2 s = (q - vec2(0.0, -0.13)) / 1.35;                       // a sun with a face
			float sa = atan(s.y, s.x), sr = length(s);
			float ray = smoothstep(px, -px, sr - 0.17 - 0.09 * step(0.5, fract(sa * 1.9099 + 0.2)) * step(0.155, sr));
			c = mix(c, vec3(0.96, 0.24, 0.10), ray);
			c = mix(c, vec3(1.0, 0.97, 0.88), smoothstep(px, -px, sr - 0.135));
			c = mix(c, vec3(0.30, 0.10, 0.05), smoothstep(px, -px, length(vec2(abs(s.x) - 0.05, s.y - 0.03)) - 0.022));
			c = mix(c, vec3(0.30, 0.10, 0.05), smoothstep(0.020 + px, 0.012, abs(length(s - vec2(0.0, 0.0)) - 0.075)) * step(s.y, -0.03));
		} else if (front && welds == 1) {
			c *= 1.0 - 0.30 * smoothstep(0.02 + px, 0.0, abs(u - 0.30));
			c = mix(c, pale, smoothstep(0.016 + px * 0.5, 0.010, abs(abs(u - 0.355) - 0.025)) * dash(across, 9.0));
		}
	} else if (bk_kind == 3) {                                   // gingham, a hem sewn all round
		vec2 g = step(vec2(0.5), fract(tq * 2.0 + 0.25));
		float th = 0.5 + 0.5 * sin((tq.x - tq.y) * 6.2832 * 12.0);
		float k = (g.x + g.y) * 0.5;
		k = k > 0.4 && k < 0.6 ? mix(0.5, 0.35 + 0.35 * th, 1.0 - far) : k;
		c = mix(vec3(0.97, 0.99, 0.96), mix(col, col * col, 0.25), k * 0.96 + 0.02);
		if (front) {
			c = mix(c, col * 0.85, smoothstep(0.12 + px, 0.12 - px, e));
			c = mix(c, vec3(1.0), smoothstep(0.018 + px * 0.5, 0.010, abs(e - 0.095)) * dash(abs(oq.x) > abs(oq.y) ? tq.y : tq.x, 8.0));
		}
	} else if (bk_kind == 4) {                                   // a jumper: fat cables between rows of purl, a patch on its elbow
		vec2 q = tq;
		float cx = (fract(q.x * 1.0) - 0.5), w = 0.115 * sin(q.y * 6.2832 * 1.0);
		float a1 = abs(cx - w), a2 = abs(cx + w);
		bool over = cos(q.y * 6.2832) > 0.0;
		float d1 = over ? a1 : a2, d2 = over ? a2 : a1;
		float cb = max(sqrt(max(0.0, 1.0 - d1 * d1 * 72.0)), 0.80 * sqrt(max(0.0, 1.0 - d2 * d2 * 72.0)) * step(0.118, d1));
		float tws = 0.5 + 0.5 * sin((q.y + (over ? 1.0 : -1.0) * cx * 1.2) * 6.2832 * 6.0);
		vec2 k = knit(q, 6.0, far);
		c = cb > 0.0 ? mix(col * 0.62, mix(col, vec3(1.0), 0.16), cb * (0.70 + 0.30 * mix(tws, 0.5, far))) : col * (0.42 + 0.34 * k.y);
		lean = vec2((cx - (over ? w : -w)) * cb * 3.0, 0.0);
		bump = 0.35 + 0.65 * cb;
	} else {                                                     // socks
		vec2 k = knit(tq, 8.0, far);
		vec3 con = bk_kind == 5 ? vec3(0.96, 0.92, 0.80) : vec3(0.10, 0.16, 0.38);
		if (bk_kind == 5) {
			vec2 g = tq + vec2(0.5);
			float di = abs(fract(g.x) - 0.5) + abs(fract(g.y) - 0.5);
			c = mix(col, dark * 1.35, smoothstep(0.012 + px, 0.0, di - 0.36));
			float ln = abs(abs(fract(g.x) - 0.5) + abs(fract(g.y) - 0.5) - 0.5);
			c = mix(c, cream, smoothstep(0.022 + px * 0.5, 0.012, ln) * 0.95);
		} else {
			vec2 o = upright && !(wl || wr) ? op.xy : (wl || wr) && !upright ? op.yx : op.xy;
			float along = welds == 1 ? u : o.y;
			float st = fract((welds == 1 ? u : upright ? op.y : op.x) * 3.0 + 0.5);
			c = mix(col, cream, smoothstep(0.30 + px * 3.0, 0.30 - px * 3.0, abs(st - 0.5)));
			c = mix(c, col, smoothstep(0.10, 0.08, abs(st - 0.5)) * 0.0);
		}
		if (front) {
			if (welds == 2 && upright && (wl || wr)) {              // the heel, on the outside of the bend
				vec2 oc = vec2(wl ? 0.5 : -0.5, wd ? 0.5 : -0.5);
				float r = length(p - oc) - 0.74;
				if (bk_kind == 6) c = col;
				c = mix(c, con, smoothstep(px, -px, r));
				c *= 1.0 - 0.30 * smoothstep(0.03, 0.0, abs(r));
			}
			if (welds == 1) {
				if (at_.x > 1.5) {                               // the toe
					float r = 0.02 - u + 0.35 * across * across;
					c = mix(c, con, smoothstep(px, -px, r));
					c *= 1.0 - 0.30 * smoothstep(0.03, 0.0, abs(r));
				} else if (at_.x < 0.5) {                        // the cuff, ribbed
					float rb = 0.5 + 0.5 * cos(across * 6.2832 * 7.0), m = smoothstep(0.02 - px, 0.02 + px, u);
					c = mix(c, con * (0.70 + 0.38 * rb), m);
					c *= 1.0 - 0.35 * smoothstep(0.035, 0.0, abs(u - 0.02));
				}
			}
		}
		c *= k.x * 1.05;
		bump = k.y;
	}
	// folds: soft light on what is soft
	vec2 fq = tq * 1.5 + 7.0 * at_.y + float(bk_kind) * 3.0;
	const float H = 0.10;
	float f0 = vnoise(vec2(fq.x + fq.y * 0.6, (fq.y - fq.x * 0.5) * 0.45) * 1.35), fx = vnoise(vec2(fq.x + H + fq.y * 0.6, (fq.y - (fq.x + H) * 0.5) * 0.45) * 1.35), fy = vnoise(vec2(fq.x + (fq.y + H) * 0.6, (fq.y + H - fq.x * 0.5) * 0.45) * 1.35);
	vec2 fg = vec2(f0 - fx, f0 - fy) / H * 0.50;
	vec2 sk = sign(op.xy) * smoothstep(vec2(0.24), vec2(0.50), abs(oq.xy));
	if (front) n = normalize(n + vec3(fg + sk * 0.95 + lean * 0.35, 0.0));
	const vec3 SUN = vec3(-0.42, 0.70, 0.58);
	float lam = clamp(dot(n, SUN), 0.0, 1.0);
	c *= vec3(0.46, 0.50, 0.58) + vec3(0.78, 0.74, 0.66) * lam;
	c *= 0.93 + 0.10 * (bump - 0.5);
	// the seam round it, and the down on it that takes the light
	if (front) c *= 1.0 - 0.40 * smoothstep(0.055, 0.0, e);
	c += mix(col, vec3(1.0), 0.5) * pow(1.0 - clamp(n.z, 0.0, 1.0), 2.0) * 0.14;
	c *= 1.0 + 0.03 * heat + 0.04 * beat * heat * 0.4;
	c += col * piece * 0.07;
	if (dying > 0.5) c = mix(c, vec3(1.0), smoothstep(0.10, 0.0, bk2.y) * 0.7);
	// armed: the piece burns
	float a = armed * step(0.9, piece);
	if (a > 0.0) {
		float edge = block_edge(op);
		float f = fbm(face_uv(op, on) * 3.0 + vec2(at_.z * 57.0, -clock * 3.0));
		vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), f) * (1.2 + 1.6 * pow(edge, 2.0)) * (0.8 + 0.3 * sin(clock * 14.0));
		c = mix(c, fire * 0.6, a * (0.35 + 0.45 * f));
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = vec3(0.0), emi = c;
	block_end(alb, emi, op, on);
	ALBEDO = alb + emi;
}
