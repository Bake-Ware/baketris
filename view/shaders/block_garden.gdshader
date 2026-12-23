shader_type spatial;
render_mode cull_disabled, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a a seed
varying flat vec3 own_;
#define turn own_.x
#define leaf_ own_.y      // 0 the bush, 1 a petal, 2 a green leaf, 3 a flower's heart
#define lh own_.z      // its own number
varying vec3 op;
varying vec3 on;
// Plants, one kind a colour: a dark bush, and on it leaves and petals of real shape (BlockMesh.plant), put
// where each kind has them by the corners: 0 roses, 1 cornflowers, 2 marigolds, 3 blue-green succulents,
// 4 lavender, 5 fern, 6 poppies. They sway, shiver when something lands, and open as the energy climbs.
varying vec3 luv_;
#define lz luv_.z            // how far out of the bush
#define luv luv_.xy      // along it 0..1, across it -1..1
varying vec3 lit;             // the light on it, worked out at its corners: so many small leaves are dear any other way
global uniform vec4 gust;     // x a thing has landed (1, going), yz where

void petal(int i, float u, float v, out vec3 at, out vec3 nn, out float what, out vec3 root, out float far, vec3 mid) {
	float s1 = inst.a, k = float(i);
	float h = bk_h(k * 0.37 + s1 * 9.0 + 0.11), h2 = bk_h(k * 0.73 + s1 * 5.0 + 0.57);
	float open = clamp(0.62 + 0.13 * heat + 0.05 * beat, 0.0, 1.05);
	vec3 c = vec3(0.0, 0.0, 0.46);                     // where it grows from
	float az = 0.0, tilt = 0.4, L = 0.2, W = 0.1, curl = 0.2, cup = 0.3, r0 = 0.0, tip = 1.0;
	what = 1.0;
	// a bush of a kind goes on over the next one: a flower stands a little off the middle, never the same way
	vec2 off = (vec2(bk_h(s1 * 11.0 + 0.3), bk_h(s1 * 17.0 + 0.7)) - 0.5) * 0.26;
	float ga = 2.39996;
	int kd = bk_kind;
	if (i >= 50) {                                     // all of them: leaves that stand out round the edge
		float e = k - 50.0;
		az = (e + 0.5) / 14.0 * 6.2832 + h * 0.3;
		vec2 d = vec2(cos(az), sin(az));
		d /= max(abs(d.x), abs(d.y));
		bool shut = (d.x > 0.98 && bk_has(bk.x, 8)) || (d.x < -0.98 && bk_has(bk.x, 4)) || (d.y > 0.98 && bk_has(bk.x, 1)) || (d.y < -0.98 && bk_has(bk.x, 2));
		c = vec3(d * 0.40, 0.18 + 0.22 * h);
		tilt = 0.25 + 0.5 * h2; L = shut ? 0.0 : 0.15 + 0.07 * h2; W = kd == 5 || kd == 4 ? 0.028 : 0.055; curl = 0.25; cup = 0.2;
		what = kd == 3 ? 1.0 : 2.0;
	} else if (kd == 0) {                              // a big rose and a small one
		float big = i < 30 ? 1.0 : 0.0, n = big > 0.5 ? k : k - 30.0, q = big > 0.5 ? 30.0 : 20.0;
		float sz = big > 0.5 ? 0.42 : 0.29;
		c.xy = big > 0.5 ? off * 0.55 + vec2(-0.07, 0.06) : vec2(0.29, -0.29) + off * 0.2;
		float t = sqrt((n + 0.6) / q);
		az = n * ga; r0 = 0.03 + 0.10 * t * sz * 3.0;
		L = sz * (0.34 + 0.62 * t); W = sz * (0.30 + 0.48 * t);
		tilt = mix(1.45, 0.12, t * t * open); curl = 0.55 * t; cup = 0.55; tip = 0.55;
		c.z += 0.05 * big + 0.05 * (1.0 - t);
	} else if (kd == 1) {                              // seven cornflowers
		float n = floor(k / 7.0), p = k - n * 7.0;
		float a = n * 1.0472 + s1 * 3.0;
		c.xy = n < 6.0 ? vec2(cos(a), sin(a)) * 0.34 : vec2(0.0);
		c.xy += off * 0.25;
		c.z += 0.10 - 0.18 * dot(c.xy, c.xy);
		az = p * 0.8976 + n; L = 0.205; W = 0.092; tilt = mix(1.0, 0.30, open) + 0.1 * h; curl = 0.5; cup = -0.3; tip = 1.5; r0 = 0.015;
		if (n > 6.5) L = 0.0;
	} else if (kd == 2) {                              // one marigold, tight and round
		float t = sqrt((k + 0.5) / 50.0);
		c.xy = off * 0.35; az = k * ga; r0 = 0.33 * t;
		L = 0.12 + 0.15 * t; W = 0.062 + 0.040 * t; tilt = mix(1.45, 0.15, t * open); curl = 0.35; cup = 0.4; tip = 0.35;
		c.z += 0.13 * (1.0 - t * t);
	} else if (kd == 3) {                              // a rosette of thick leaves
		float t = sqrt((k + 0.4) / 34.0);
		c.xy = off * 0.4; az = k * ga; r0 = 0.14 * t;
		L = 0.12 + 0.34 * t; W = 0.070 + 0.085 * t; tilt = mix(1.35, 0.22, t * open); curl = -0.18 * t; cup = 0.75; tip = 2.0;
		c.z += 0.03;
		if (i >= 34) {                                 // and a small one
			float t2 = sqrt((k - 33.6) / 16.0);
			c.xy = vec2(-0.32, 0.31); az = k * ga; r0 = 0.05 * t2; L = 0.05 + 0.12 * t2; W = 0.03 + 0.04 * t2; tilt = mix(1.3, 0.3, t2);
		}
	} else if (kd == 4) {                              // five spikes of lavender, ten buds each
		float n = floor(k / 10.0), p = k - n * 10.0;
		float x = (n - 2.0) * 0.2 + (bk_h(n + s1 * 7.0) - 0.5) * 0.10;
		float y0 = -0.40 + 0.18 * bk_h(n * 1.7 + s1 * 3.0);
		c = vec3(x + (p / 10.0) * (x + 0.02) * 0.25, y0 + p * 0.076, 0.50 + 0.09 * sin(p * 0.33) + 0.05 * bk_h(n * 3.1 + s1));
		az = p * 2.1 + n + 1.5708; L = 0.150 - 0.006 * p; W = 0.066; tilt = 0.55; curl = -0.2; cup = 0.6; tip = 1.2;
		if (p < 1.5) { what = 2.0; L = 0.16; W = 0.02; az = -1.5708; tilt = 0.1; }
	} else if (kd == 5) {                              // three fronds of a fern, leaflets by the pair
		float n = floor(k / 16.0), p = k - n * 16.0;
		float s = mod(p, 2.0) * 2.0 - 1.0, q = floor(p * 0.5) / 7.0;
		float a = 1.5708 + (n - 1.0) * 0.95 + (s1 - 0.5) * 0.7;
		vec2 d = vec2(cos(a), sin(a));
		vec2 b0 = vec2((n - 1.0) * -0.08, -0.36) + off * 0.3;
		c = vec3(b0 + d * q * 0.80 + vec2(-d.y, d.x) * q * q * (n - 1.0) * -0.10, 0.47 + 0.20 * sin(q * 2.6));
		az = a + s * 1.25; L = 0.25 * (1.0 - 0.75 * q) * (0.75 + 0.5 * min(q * 4.0, 1.0)); W = 0.052; tilt = 0.12; curl = 0.35; cup = 0.35; tip = 1.6;
		if (n > 2.5) { c = vec3(b0, 0.6); L = 0.12; az = a + k; }
	} else {                                           // a poppy: a few great petals, a dark heart
		c.xy = off * 0.6;
		if (i < 10) {
			float t = i < 5 ? 1.0 : 0.72;
			az = k * 1.2566 + (i < 5 ? 0.0 : 0.63) + s1 * 6.0; L = 0.52 * t; W = 0.32 * t; tilt = mix(1.2, 0.20, open) + (i < 5 ? 0.0 : 0.35); curl = 0.12; cup = 0.35; tip = 0.35; r0 = 0.02;
			c.z += 0.02;
		} else if (i < 34) {
			float t = sqrt((k - 9.5) / 24.0);
			az = k * ga; r0 = 0.02 + 0.09 * t; L = 0.05 + 0.05 * t; W = 0.014; tilt = mix(1.5, 0.7, t); curl = 0.0; cup = 0.0; c.z += 0.07; what = 3.0;
		} else {
			az = k * ga; r0 = 0.30; L = 0.17; W = 0.035; tilt = 0.12; what = 2.0; c.z -= 0.02;
		}
	}
	// the wind, and what lands
	vec3 w = mid + c;
	float near = gust.x * exp(-0.10 * dot(w.xy - gust.yz, w.xy - gust.yz));
	float sw = sin(clock * 1.7 + heat_t * 0.6 + w.x * 0.9 + w.y * 0.6) * 0.045 + near * 0.35 * sin(clock * 31.0 + h * 9.0);
	az += sw;
	tilt += sw * 0.8 + near * 0.25 * sin(clock * 27.0 + h2 * 9.0);
	L *= 0.86 + 0.28 * h2;
	float ca = cos(az), sa = sin(az), ct = cos(tilt), st = sin(tilt);
	vec3 r = vec3(ca, sa, 0.0), side = vec3(-sa, ca, 0.0), z = vec3(0.0, 0.0, 1.0);
	float prof = sin(3.1416 * pow(clamp(u, 0.0, 1.0), tip > 1.0 ? 1.0 / tip : 1.0) * (tip < 1.0 ? 0.80 : 1.0)) * (tip < 1.0 ? 1.0 : 1.0);
	float rise = u * st - curl * u * u;
	root = c + r * r0;
	at = root + r * (L * u * ct) + z * (L * rise + cup * v * v * W * prof) + side * (W * prof * v);
	nn = normalize(z * max(ct, 0.15) * 1.0 - r * (st - 2.0 * curl * u) - side * cup * 1.6 * v);
	if (L <= 0.0) at = vec3(0.0);
	far = clamp((at.z - 0.42) * 3.2, 0.0, 1.0);
}
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	vec4 bit = CUSTOM0;
	leaf_ = 0.0;
	luv = vec2(0.0);
	lh = 0.0;
	lz = 0.0;
	if (UV2.y > 0.5) {
		vec3 at, root;
		float lf, z_;
		int i = int(UV2.x + 0.5);
		petal(i, UV.x, UV.y, at, bn, lf, root, z_, MODEL_MATRIX[3].xyz);
		leaf_ = lf;
		lz = z_;
		luv = UV;
		lh = bk_h(UV2.x * 0.91 + inst.a * 13.0);
		op = at;
		op.z = 0.5;
		// thrown about, its flowers go on facing whoever looks: they slide round to the side that shows
		vec3 f = normalize(vec3(MODEL_MATRIX[0].z, MODEL_MATRIX[1].z, MODEL_MATRIX[2].z) + vec3(0.001, 0.0, 0.0));
		if (f.z < 0.92) {
			f = normalize(mix(vec3(0.0, 0.0, 1.0), f, smoothstep(0.92, 0.70, f.z)));
			vec3 ax = normalize(cross(vec3(0.0, 0.0, 1.0), f) + vec3(0.0, 0.0001, 0.0));
			mat3 m = bk_rot(ax, acos(clamp(f.z, -1.0, 1.0)));
			vec3 up = f * (0.5 / max(abs(f.x), max(abs(f.y), abs(f.z))) - 0.5);
			at = m * at + up;
			root = m * root + up;
			bn = m * bn;
		}
		VERTEX = at;
		bit = vec4(root, UV2.x);
		on = vec3(0.0, 0.0, 1.0);
	} else {
		VERTEX = block_join(VERTEX, bn);
		op = VERTEX;
		on = bn;
		VERTEX = block_weld(VERTEX, op);
		bit = vec4(0.0, 0.0, 0.0, 99.0);
	}
	turn = morph_glow(MODEL_MATRIX[3].xyz);
	VERTEX = block_die(morph_shape(VERTEX, MODEL_MATRIX[3].xyz), bn, bit, inst.a, MODEL_MATRIX[3].xyz);
	NORMAL = bn;
	vec3 wn = normalize(mat3(MODEL_MATRIX) * bn);
	if (leaf_ > 0.5 && wn.z < 0.0) wn = -wn;
	float sun = max(dot(wn, vec3(0.36, 0.72, 0.60)), 0.0);
	lit = vec3(0.30, 0.27, 0.36) * (0.75 + 0.25 * wn.y) + vec3(0.98, 0.93, 1.04) * sun + vec3(0.34, 0.20, 0.09) * max(-wn.x * sign(MODEL_MATRIX[3].x) * -1.0, 0.0);
	bk_light.a = 0.0;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}
void fragment() {
	vec3 col = inst.rgb;
	vec3 green = mix(vec3(0.045, 0.125, 0.030), col, 0.13);
	if (bk_kind == 5) green = col * 0.45;
	vec3 c;
	float glow = 0.0;
	if (leaf_ < 0.5) {                                 // the bush between them
		vec2 tq = face_uv(op + bk_org, on);
		float n = vnoise(tq * 7.0);
		c = green * (0.22 + 0.25 * n) + col * 0.04 * n;
		for (int k = 0; k < 2; k++) {                  // small leaves, two layers
			vec2 p = tq * (k == 0 ? 6.3 : 5.1) + float(k) * vec2(3.7, 8.1);
			p.x += 0.5 * mod(floor(p.y), 2.0);
			vec2 i = floor(p);
			float h = ihash(i), a = h * 6.28;
			vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * (fract(p) - 0.5);
			float in_ = smoothstep(0.03, -0.03, abs(q.y) - 0.24 * (1.0 - 5.2 * q.x * q.x));
			c = mix(c, (green * (0.55 + 0.75 * fract(h * 7.3)) + col * 0.13) * (0.75 + 0.5 * step(0.0, q.y)), in_ * (k == 0 ? 0.8 : 1.0));
		}
	} else if (leaf_ < 1.5) {
		float v = abs(luv.y);
		vec3 lo = col * col * 0.75 + col * 0.10, hi = mix(col, vec3(1.0, 0.96, 0.88), 0.22);
		c = mix(lo, col, smoothstep(0.0, 0.55, luv.x));
		c = mix(c, hi, smoothstep(0.55, 1.0, luv.x) * 0.8);
		c *= 0.80 + 0.34 * lh;
		c *= 1.0 - 0.22 * smoothstep(0.22, 0.0, v) * step(0.1, float(bk_kind == 5 || bk_kind == 3));       // the rib
		if (bk_kind == 3) c = mix(c, vec3(0.95, 0.45, 0.50), smoothstep(0.80, 1.0, luv.x) * 0.55);       // its tips blush
		if (bk_kind == 6) c = mix(c, vec3(0.05, 0.02, 0.03), smoothstep(0.34, 0.16, luv.x) * 0.9);       // the poppy's dark eye
		if (bk_kind == 1) c = mix(c, lo * 0.8 + vec3(0.05, 0.0, 0.08), smoothstep(0.3, 0.0, luv.x));
		c *= 0.62 + 0.38 * smoothstep(0.0, 0.5, lz);
		glow = 1.0;
	} else if (leaf_ < 2.5) c = mix(green * 0.8, green * 1.7 + col * 0.10, luv.x) * (0.75 + 0.5 * lh);
	else c = mix(vec3(0.02, 0.012, 0.02), vec3(0.75, 0.60, 0.20), smoothstep(0.7, 0.9, luv.x));
	ALBEDO = c;
	vec3 EMI = c * (0.16 + 0.10 * glow + 0.04 * heat + 0.05 * beat * heat * 0.4) + col * piece * 0.10 * glow;
	// armed: the piece burns
	float a = armed * step(0.9, piece);
	if (a > 0.0) {
		float edge = block_edge(op);
		float f = fbm(face_uv(op, on) * 3.0 + vec2(inst.a * 57.0, -clock * 3.0));
		vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), f) * (1.2 + 1.6 * pow(edge, 2.0)) * (0.8 + 0.3 * sin(clock * 14.0));
		EMI = mix(EMI, fire * 0.42, a * (0.45 + 0.45 * f));
		ALBEDO = mix(ALBEDO, vec3(0.25, 0.06, 0.02), a * 0.8);
	}
	EMI = mix(EMI, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = ALBEDO, emi = EMI;
	block_end(alb, emi, op, on);
	ALBEDO = alb * lit + emi;
}
