shader_type spatial;
render_mode cull_disabled, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a a seed
varying flat vec3 own_;
#define turn own_.x
#define part own_.y      // 0 the moss, 1 a dome, 2 a leaf
#define no own_.z      // which
varying vec4 op_;
#define op op_.xyz
#define up_ op_.w      // how far out of the moss
varying vec3 on;
// Cushions of moss, wet, and on each what grows there: 0 sundew with its drops, 1 blue berries, 2 moss in fruit (golden capsules on
// stalks), 3 strings of pearls, 4 violet mushrooms, 5 ferns, 6 snails' shells. Its parts (view/more/terra.gd) are 5 domes and 34
// leaves that the corners put where each kind has them. A body of a colour is one bed of moss: it swells and dips as one.
varying vec2 luv;             // on a dome: across it, -1..1; on a leaf: along 0..1 and across -1..1
varying vec3 wn;              // the way it faces
global uniform vec4 gust;     // x a thing has landed (1, going), yz where

float bed(vec2 w) { return vnoise(w * 1.7 + 3.0) * 0.65 + vnoise(w * 3.9 + 11.0) * 0.35; }

// where dome i of a kind stands (xyz), how big (w); flat_: how flat it is
vec4 dome(int i, float s, out float flat_, out float lean) {
	float k = float(i), h = bk_h(s * 9.0 + k * 0.31 + 0.17), h2 = bk_h(s * 5.0 + k * 0.77 + 0.41);
	vec2 off = (vec2(bk_h(s * 11.0 + 0.3), bk_h(s * 17.0 + 0.7)) - 0.5);
	flat_ = 1.0; lean = 0.0;
	if (bk_kind == 0) {                                // the drops at the ends of the sundew's arms
		float a = k * 1.2566 + s * 6.0;
		return vec4(off * 0.16 + vec2(cos(a), sin(a)) * (0.27 + 0.05 * h), 0.68 + 0.05 * h2, 0.060 + 0.022 * h);
	}
	if (bk_kind == 1) {                                // a bunch of berries
		float a = k * 1.2566 + s * 9.0;
		return i == 4 ? vec4(off * 0.30, 0.64, 0.175) : vec4(off * 0.30 + vec2(cos(a * 1.25), sin(a * 1.25)) * (0.235 + 0.03 * h), 0.53, 0.135 + 0.035 * h2);
	}
	if (bk_kind == 2) {                                // five capsules
		float x = (k - 2.0) * 0.175 + (h - 0.5) * 0.08;
		flat_ = 1.75; lean = x * -1.3;
		return vec4(x * 1.25 + off.x * 0.12, 0.10 + 0.26 * h2, 0.66 + 0.08 * h, 0.066 + 0.014 * h);
	}
	if (bk_kind == 3) {                                // pearls: the rest of them are painted by the moss
		float t = k / 4.0, a = s * 6.28;
		vec2 d = vec2(cos(a), sin(a)), n = vec2(-d.y, d.x);
		return vec4(d * (t - 0.5) * 0.74 + n * (0.26 * sin(t * 3.14 + s * 2.0) - 0.12), 0.60 + 0.06 * sin(t * 3.14), 0.128 - 0.018 * abs(k - 2.0));
	}
	if (bk_kind == 4) {                                // mushrooms: a big one, two less, two buds
		flat_ = 0.62;
		if (i == 0) return vec4(off * 0.22 + vec2(-0.09, 0.08), 0.68, 0.275);
		if (i == 1) return vec4(off * 0.22 + vec2(0.24, -0.20), 0.62, 0.175);
		if (i == 2) return vec4(off * 0.22 + vec2(-0.25, -0.27), 0.58, 0.125);
		return vec4(off * 0.2 + vec2(0.30 - 0.05 * k, 0.20 + 0.03 * k) * (i == 3 ? 1.0 : -0.4), 0.52, 0.06);
	}
	if (bk_kind == 6) {                                // a shell, and a little one
		flat_ = 0.72;
		if (i == 0) return vec4(off * 0.18 + vec2(-0.05, 0.05), 0.56, 0.335);
		if (i == 1) return vec4(off * 0.18 + vec2(0.29, -0.29), 0.50, 0.150);
		return vec4(0.0);
	}
	return vec4(0.0);
}
// leaf i: where it grows from, which way (az round, tilt up), how long, how wide
void leaf(int i, float s, out vec3 c, out float az, out float tilt, out vec2 lw, out float curl) {
	float k = float(i), h = bk_h(k * 0.37 + s * 9.0 + 0.11), h2 = bk_h(k * 0.73 + s * 5.0 + 0.57);
	vec2 off = (vec2(bk_h(s * 11.0 + 0.3), bk_h(s * 17.0 + 0.7)) - 0.5);
	c = vec3(0.0, 0.0, 0.45); az = 0.0; tilt = 0.3; lw = vec2(0.0); curl = 0.1;
	if (i >= 18) {                                     // all: sprigs of moss that stand out round the edge
		float e = k - 18.0;
		az = (e + 0.5) / 16.0 * 6.2832 + (h - 0.5) * 0.5;
		vec2 d = vec2(cos(az), sin(az));
		d /= max(abs(d.x), abs(d.y));
		bool shut = (d.x > 0.98 && bk_has(bk.x, 8)) || (d.x < -0.98 && bk_has(bk.x, 4)) || (d.y > 0.98 && bk_has(bk.x, 1)) || (d.y < -0.98 && bk_has(bk.x, 2));
		c = vec3(d * 0.44, 0.10 + 0.30 * h2);
		tilt = 0.15 + 0.5 * h; lw = vec2(0.13 + 0.07 * h2, 0.034); curl = -0.2;
		if (shut && bk_who < 2) lw = vec2(0.0);
		return;
	}
	float open = clamp(0.80 + 0.10 * heat + 0.05 * beat, 0.0, 1.15);
	if (bk_kind == 0) {                                // the sundew's red arms: five with a drop at the end, the rest short
		if (i < 5) { az = k * 1.2566 + s * 6.0; c.xy = off * 0.16; float fl, le; vec4 q = dome(i, s, fl, le); vec2 d = q.xy - c.xy; lw = vec2(length(d) / 0.93, 0.055); tilt = 0.42; curl = 0.0; }
		else { az = k * 2.39996; c.xy = off * 0.16; lw = vec2(0.20 + 0.08 * h, 0.042) * open; tilt = 0.55 + 0.35 * h2; }
	} else if (bk_kind == 1) {                         // small leaves between the berries
		if (i < 8) { az = k * 0.785 + s * 5.0; c.xy = off * 0.30 + vec2(cos(az), sin(az)) * 0.14; c.z += 0.03; lw = vec2(0.26 + 0.06 * h, 0.085); tilt = 0.18; curl = 0.25; }
	} else if (bk_kind == 2) {                         // stalks, two leaves long, up to the capsules
		if (i < 5) { float fl, le; vec4 q = dome(i, s, fl, le); c = vec3(q.x * 0.62, -0.32 + 0.06 * h, 0.50); vec2 d = q.xy - c.xy; az = atan(d.y, d.x); lw = vec2(length(d), 0.021); tilt = 0.35; curl = 0.0; }
		else { az = k * 2.39996; c.xy = vec2(cos(k * 4.1), sin(k * 5.7)) * 0.24; lw = vec2(0.17 + 0.05 * h, 0.040); tilt = 0.7; }
	} else if (bk_kind == 4) {
		if (i < 10) { az = k * 2.39996; c.xy = off * 0.2 + vec2(cos(k * 2.1), sin(k * 3.3)) * 0.30; lw = vec2(0.17 + 0.06 * h, 0.040); tilt = 0.6; }
	} else if (bk_kind == 5) {                         // two fronds, nine leaflets each
		float n = i < 9 ? 0.0 : 1.0, p = k - n * 9.0;
		float a = 1.5708 + (n - 0.5) * 1.25 + (s - 0.5) * 1.1;
		vec2 d = vec2(cos(a), sin(a)), sd = vec2(-d.y, d.x);
		float q = (floor(p * 0.5) + 0.35) / 4.4, sg = mod(p, 2.0) * 2.0 - 1.0;
		vec2 b0 = vec2((0.5 - n) * 0.16, -0.40) + off * 0.12;
		c = vec3(b0 + d * q * 0.86 + sd * q * q * (0.5 - n) * 0.25, 0.50 + 0.18 * sin(q * 2.7));
		az = a + sg * 1.15; lw = vec2(0.33 * (1.0 - 0.72 * q), 0.082 * (1.0 - 0.35 * q)); tilt = 0.10; curl = 0.35;
		if (p > 7.5) { az = a; lw = vec2(0.26, 0.055); c.xy = b0 + d * 0.74; }
	} else if (i < 6) {                                // a few blades round the shells and the pearls
		az = k * 1.0472 + s * 9.0; c.xy = vec2(cos(az), sin(az)) * 0.27; lw = vec2(0.20 + 0.05 * h, 0.05); tilt = 0.35;
	}
}
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	vec3 mid = MODEL_MATRIX[3].xyz;
	part = UV2.y;
	no = UV2.x;
	luv = UV;
	up_ = 0.0;
	float k_ = dying > 0.5 ? bk2.y : 0.0;
	float burst = smoothstep(0.0, 0.30, k_), away = max(k_ - 0.24, 0.0);
	vec3 fling = vec3(0.0);
	if (part < 0.5) {
		VERTEX = block_join(VERTEX, bn);
		op = VERTEX;
		on = bn;
		vec3 w = op + bk_org;
		vec3 v = block_weld(VERTEX, op);
		float b = bed(w.xy);
		float wall = bk_who == 1 ? 1.0 : smoothstep(5.02, 4.75, abs(mid.x + op.x)) * smoothstep(-0.02, 0.2, mid.y + op.y);
		if (bk_who < 2) v.xy += (vec2(vnoise(w.xy * 2.7 + 5.0), vnoise(w.yx * 2.7 + 31.0)) - 0.5) * 0.17 * wall;
		v.z += (b - 0.42) * 0.26 * smoothstep(-0.1, 0.45, op.z);
		VERTEX = v;
		wn = bn;
	} else if (part < 1.5) {
		float fl, le;
		int i = int(no + 0.5);
		vec4 d = dome(i, inst.a, fl, le);
		float near = gust.x * exp(-0.10 * dot(mid.xy + d.xy - gust.yz, mid.xy + d.xy - gust.yz));
		vec3 sw = vec3(sin(clock * 1.6 + mid.x + float(i)), cos(clock * 1.3 + mid.y * 1.7 + float(i)), 0.0) * (bk_kind == 2 || bk_kind == 0 ? 0.022 : 0.005) + vec3(sin(clock * 34.0 + float(i) * 2.0), cos(clock * 29.0 + float(i)), 0.0) * near * 0.07;
		vec3 v = VERTEX;
		if (bk_kind == 2) v.y *= fl; else v.z *= fl;
		float cl = cos(le), sl = sin(le);
		v.xy = mat2(vec2(cl, sl), vec2(-sl, cl)) * v.xy;
		float grow = d.w * (1.0 + 0.05 * beat * heat * 0.4) * (1.0 + 0.9 * burst);
		VERTEX = d.xyz + sw + v * grow;
		if (d.w <= 0.0) VERTEX = vec3(0.0);
		op = vec3(d.xy, 0.5);
		on = vec3(0.0, 0.0, 1.0);
		wn = normalize(vec3(v.xy, v.z / max(fl * fl, 0.2) * (bk_kind == 2 ? 3.0 : 1.0)));
		up_ = 1.0;
		fling = vec3(d.xy * 7.0 + vec2(0.0, 3.5), 7.0 + 4.0 * bk_h(no + inst.a));
	} else {
		vec3 c; float az, tilt, curl; vec2 lw;
		int i = int(no + 0.5);
		leaf(i, inst.a, c, az, tilt, lw, curl);
		float h = bk_h(no * 0.91 + inst.a * 13.0);
		float near = gust.x * exp(-0.10 * dot(mid.xy + c.xy - gust.yz, mid.xy + c.xy - gust.yz));
		float sw = sin(clock * 1.7 + heat_t * 0.6 + mid.x * 0.9 + mid.y * 0.6 + h * 2.0) * 0.05 + near * 0.4 * sin(clock * 31.0 + h * 9.0);
		az += bk_kind == 2 && i < 5 ? 0.0 : sw;
		lw *= 1.0 + vec2(1.1, 0.5) * burst;
		float u = UV.x, v_ = UV.y;
		vec3 r = vec3(cos(az), sin(az), 0.0), sd = vec3(-sin(az), cos(az), 0.0);
		float prof = bk_kind == 2 && i < 5 ? 1.0 : sin(3.1416 * pow(clamp(u, 0.0, 1.0), 0.75));
		float rise = u * sin(tilt) - curl * u * u;
		VERTEX = c + r * (lw.x * u * cos(tilt)) + vec3(0.0, 0.0, lw.x * rise + 0.4 * v_ * v_ * lw.y * prof) + sd * lw.y * prof * v_;
		if (lw.x <= 0.0) VERTEX = vec3(0.0);
		op = vec3(VERTEX.xy, 0.5);
		on = vec3(0.0, 0.0, 1.0);
		wn = normalize(vec3(0.0, 0.0, cos(tilt)) - r * (sin(tilt) - 2.0 * curl * u) - sd * 0.8 * v_);
		up_ = clamp((VERTEX.z - 0.42) * 3.0, 0.0, 1.0);
		fling = vec3(r.xy * 4.0 + c.xy * 5.0 + vec2(0.0, 2.5 * h), 5.0 + 6.0 * h);
	}
	if (dying > 0.5) {
		// everything on it shoots up at once, then the bed gives: moss, stalks and drops go their own ways
		float t = away * 0.9;
		vec3 q = VERTEX;
		if (part < 0.5) {
			vec3 ball = normalize(q + 0.0001) * (0.62 + 2.2 * away * (1.0 - 0.4 * away));
			VERTEX = mix(q * (1.0 + 0.16 * burst), ball, smoothstep(0.16, 0.42, k_)) + vec3(0.0, 0.0, 0.5 * burst);
		} else {
			float a = t * (9.0 + 8.0 * bk_h(no * 1.7 + 0.2)) * (no > 9.0 ? -1.0 : 1.0);
			vec3 pv = vec3(op.xy, 0.5);
			VERTEX = pv + bk_rot(vec3(0.0, 0.0, 1.0), a) * (q - pv) * (1.0 - smoothstep(0.65, 1.0, k_)) + fling * t * 1.3 + vec3(mid.x * 0.25 * t * 4.0, -0.5 * 26.0 * t * t, 0.0);
		}
	}
	turn = morph_glow(mid);
	VERTEX = block_die(morph_shape(VERTEX, mid), bn, CUSTOM0, inst.a, mid);
	NORMAL = bn;
	wn = normalize(mat3(MODEL_MATRIX) * wn);
	bk_light.a = 0.0;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, wn, step(0.9, piece));
}
void fragment() {
	vec3 col = inst.rgb;
	vec2 tq = face_uv(op + bk_org, on);
	float px = fwidth(tq.x) + fwidth(tq.y);
	vec3 n = normalize(wn);
	const vec3 SUN = vec3(-0.39, 0.72, 0.57);
	vec3 green = mix(vec3(0.035, 0.11, 0.022), col, 0.20);
	vec3 c;
	float wet = 0.0;                                                     // how strongly it shines back
	if (part < 0.5) {
		// cushions: each a round of moss, dark where two meet
		vec2 p = tq * 2.35 + (vec2(vnoise(tq * 4.0), vnoise(tq * 4.0 + 19.0)) - 0.5) * 0.55;
		vec2 pi_ = floor(p), f = p - pi_;
		float a = 9.0, b = 9.0, id = 0.0; vec2 av = vec2(0.0);
		vec2 o0 = floor(f - 0.5);
		for (int k = 0; k < 4; k++) {
			vec2 o = o0 + vec2(float(k & 1), float(k >> 1));
			float h = ihash(pi_ + o + 7.0);
			vec2 e = f - (o + 0.5 + 0.26 * vec2(sin(h * 40.0), cos(h * 71.0)));
			float d = dot(e, e);
			if (d < a) { b = a; a = d; av = e; id = h; } else b = min(b, d);
		}
		float gap = sqrt(b) - sqrt(a);
		float dome_ = 0.30 + 0.70 * smoothstep(0.0, 0.45, gap);
		n = normalize(n + vec3(av * 1.05, 0.0) * step(0.5, abs(on.z)) + vec3(av.x, 0.0, av.y) * step(0.5, abs(on.y)));
		// its sprigs: little stars, and the felt they make far off
		float felt = vnoise(tq * 15.0) * 0.6 + vnoise(tq * 31.0 + 7.0) * 0.4;
		vec2 g = tq * 10.0 + vec2(0.5 * mod(floor(tq.y * 10.0), 2.0), 0.0), gi = floor(g), gf = g - gi - 0.5;
		float gh = ihash(gi);
		gf += (vec2(fract(gh * 17.0), fract(gh * 41.0)) - 0.5) * 0.35;
		float gr = length(gf), ga = atan(gf.y, gf.x) + gh * 6.0;
		float star = smoothstep(0.08, -0.08, gr - 0.20 - 0.26 * abs(cos(ga * 2.5))) * (1.0 - smoothstep(0.035, 0.07, px));
		float lump = dome_ * (0.30 + 0.85 * felt);
		vec3 deep = col * col * 0.42 + vec3(0.004, 0.014, 0.004);
		vec3 tip = mix(col * 1.12, vec3(0.90, 1.0, 0.52), 0.20);
		c = mix(deep, col, smoothstep(0.10, 0.80, lump));
		c = mix(c, tip, star * (0.35 + 0.45 * gh) + smoothstep(0.62, 0.95, felt * dome_) * 0.55);
		c *= 0.90 + 0.22 * (id - 0.5);
		float lam = clamp(dot(n, SUN), 0.0, 1.0);
		c *= vec3(0.30, 0.34, 0.36) + vec3(1.00, 0.98, 0.86) * lam * 1.05;
		// light comes through its edge
		vec3 oq = block_in(op);
		float rim = max(abs(oq.x), abs(oq.y));
		c += mix(col, vec3(0.75, 1.0, 0.45), 0.25) * smoothstep(0.36, 0.52, rim + (felt - 0.5) * 0.10) * step(0.5, on.z) * (0.16 + 0.26 * smoothstep(-0.2, 0.5, oq.y));
		// dew
		vec2 q = tq * 4.3 + 3.0, qi = floor(q); vec2 qf = q - qi - 0.5;
		float qh = ihash(qi + 3.0);
		qf -= (vec2(fract(qh * 13.0), fract(qh * 37.0)) - 0.5) * 0.55;
		float R = 0.13 + 0.13 * fract(qh * 7.0), r = length(qf) / R;
		if (qh < 0.34 && r < 1.0 + px * 4.3 / R) {
			float in_ = smoothstep(1.0 + px * 2.2 / R, 1.0 - px * 2.2 / R, r);
			vec3 dr = mix(col * 0.35, col * 1.2 + 0.10, smoothstep(0.7, -0.9, (qf.y - qf.x * 0.4) / R));
			dr += vec3(1.0) * smoothstep(0.32, 0.16, length(qf / R - vec2(-0.32, 0.38))) * (0.9 + 0.3 * beat);
			c = mix(c, dr, in_);
		}
	} else if (part < 1.5) {
		vec3 base = col;
		float r = length(luv);
		wet = 1.0;
		if (bk_kind == 0) base = mix(col, vec3(1.0, 0.85, 0.90), 0.35);
		else if (bk_kind == 1) {                       // bloom on them, and the little crown
			base = mix(col * 0.62, mix(col, vec3(0.75, 0.86, 1.0), 0.45), smoothstep(0.1, 0.9, vnoise(luv * 2.2 + no * 5.0)) * 0.75);
			vec2 e = luv - vec2(cos(no * 2.1 + inst.a * 9.0), sin(no * 2.1 + inst.a * 9.0)) * 0.42;
			float ca = atan(e.y, e.x), cr = length(e);
			base = mix(base, col * 0.22, smoothstep(0.05, -0.05, cr - 0.10 - 0.13 * abs(cos(ca * 2.5))) * 0.75);
		} else if (bk_kind == 2) base = mix(col * 0.55 + vec3(0.12, 0.03, 0.0), col * 1.15, smoothstep(-0.8, 0.5, luv.y));
		else if (bk_kind == 3) base = mix(col, vec3(0.80, 1.0, 0.92), 0.12 + 0.30 * smoothstep(0.16, 0.0, abs(luv.x - 0.25)));
		else if (bk_kind == 4) {                       // spots, a pale edge
			vec2 q = luv * 2.6 + no * 3.0, qi = floor(q);
			float h = ihash(qi);
			float d = length(q - qi - 0.5 - 0.3 * (vec2(fract(h * 7.0), fract(h * 23.0)) - 0.5)) - 0.12 - 0.17 * h;
			base = mix(mix(col * 0.80, col * 1.15, 1.0 - r), vec3(0.95, 0.88, 1.0), smoothstep(0.05, -0.05, d) * step(r, 0.86) * 0.9);
			base = mix(base, col * 0.35, smoothstep(0.86, 1.0, r));
		} else {                                       // a snail's shell: one line wound in, banded
			vec2 q = luv * vec2(1.0, 1.0);
			float an = atan(q.y, q.x) + inst.a * 6.0;
			float lr = log(max(r, 0.02)) * 1.55;
			float w = fract(lr - an / 6.2832);
			float ridge = min(w, 1.0 - w);
			base = mix(col * 0.55 + vec3(0.05, 0.02, 0.0), mix(col, vec3(1.0, 0.86, 0.62), 0.50), smoothstep(0.0, 0.42, w));
			base = mix(base, vec3(0.16, 0.045, 0.012), smoothstep(0.07, 0.03, abs(w - 0.52)) * 0.75);
			base *= 0.92 + 0.12 * sin(an * 26.0 + lr * 9.0);
			base *= smoothstep(0.0, 0.10, ridge) * 0.75 + 0.25;
			n = normalize(n + vec3(normalize(luv + 0.001) * (w - 0.45) * 1.3, 0.0));
		}
		float lam = clamp(dot(n, SUN), 0.0, 1.0);
		c = base * (vec3(0.30, 0.32, 0.38) + vec3(1.02, 0.98, 0.88) * lam);
		c += col * pow(1.0 - clamp(n.z, 0.0, 1.0), 2.5) * 0.35;
		if (bk_kind == 4) c += col * (0.10 + 0.10 * heat + 0.12 * beat) * (1.0 - r);         // they glow as the energy climbs
	} else {
		float h = bk_h(no * 0.91 + inst.a * 13.0), v = abs(luv.y);
		vec3 base = no > 17.5 ? mix(col * 0.6, mix(col, vec3(0.9, 1.0, 0.5), 0.25), luv.x) : mix(green * 0.8, mix(green * 2.0, col, 0.25), luv.x);
		if (bk_kind == 5 && no < 17.5) base = mix(col * 0.38, mix(col, vec3(0.85, 1.0, 0.4), 0.25) * 1.05, luv.x) * (1.0 - 0.35 * smoothstep(0.24, 0.0, v));
		if (bk_kind == 0 && no < 17.5) base = mix(col * 0.55, mix(col, vec3(1.0, 0.7, 0.6), 0.3), luv.x);
		if (bk_kind == 2 && no < 4.5) base = mix(vec3(0.30, 0.06, 0.02), col, 0.35 + 0.4 * luv.x);
		base *= 0.75 + 0.5 * h;
		if (n.z < 0.0) n = -n;
		float lam = clamp(dot(n, SUN), 0.0, 1.0);
		c = base * (vec3(0.34, 0.38, 0.36) + vec3(0.98, 0.98, 0.80) * lam) * (0.65 + 0.35 * up_);
		c += base * smoothstep(0.5, 1.0, luv.x) * 0.20;
	}
	if (wet > 0.0) {
		vec3 hv = normalize(SUN + vec3(0.0, 0.0, 1.0));
		float sp = pow(clamp(dot(n, hv), 0.0, 1.0), bk_kind == 4 || bk_kind == 6 ? 28.0 : 60.0);
		c += vec3(1.0, 1.0, 0.94) * sp * (bk_kind == 6 ? 0.55 : 0.85) + col * pow(clamp(dot(n, normalize(vec3(0.5, -0.75, 0.45))), 0.0, 1.0), 6.0) * 0.35;
	}
	c *= 0.98 + 0.05 * heat + 0.05 * beat * heat * 0.4;
	c += col * piece * 0.10;
	if (dying > 0.5) {                                                   // spores: the bed goes up in them
		float k = bk2.y;
		c = mix(c, mix(col, vec3(0.92, 1.0, 0.62), 0.6) * 1.5, smoothstep(0.0, 0.10, k) * smoothstep(0.40, 0.12, k) * 0.8);
		if (part < 0.5) {
			float f = vnoise(op.xy * 7.0 + inst.a * 30.0) * 0.55 + vnoise(op.xy * 17.0 + op.zz * 9.0) * 0.45;
			float e = f - mix(-0.1, 0.95, smoothstep(0.26, 0.85, k));
			if (e < 0.0) discard;
			c = mix(c, mix(col, vec3(0.95, 1.0, 0.6), 0.6) * 1.6, smoothstep(0.16, 0.0, e) * step(0.2, k));
		}
	}
	// armed: the piece burns
	float a = armed * step(0.9, piece);
	if (a > 0.0) {
		float edge = block_edge(op);
		float f = fbm(face_uv(op, on) * 3.0 + vec2(inst.a * 57.0, -clock * 3.0));
		vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), f) * (1.2 + 1.6 * pow(edge, 2.0)) * (0.8 + 0.3 * sin(clock * 14.0));
		c = mix(c, fire * 0.6, a * (0.35 + 0.45 * f));
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = vec3(0.0), emi = c;
	block_end(alb, emi, op, on);
	ALBEDO = alb + emi;
}
