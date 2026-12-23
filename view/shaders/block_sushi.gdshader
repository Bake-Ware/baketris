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
#define cutk op_.w      // a cleared one: how long since the knife went by
// Seven kinds of it, a piece one whole piece: 0 salmon with its white lines, 1 mackerel with its blue back, 2 omelette with a belt of
// nori, 3 rolls side by side in one sheet, 4 a tentacle and its suckers, 5 avocado in fanned slices, 6 roe in a wall of nori.
// The fish lies on its rice, which shows all round it. A row is cut: the knife runs along it and the slices topple after it.
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	RELIEF_ON(bn);
	RELIEF_AXES;
	vec3 at = MODEL_MATRIX[3].xyz;
	turn = morph_glow(at);
	cutk = 0.0;
	if (dying > 0.5) {
		float s = CUSTOM0.x + 0.5;                                   // which slice, 0 on the left
		float x = (at.x + 5.0) / 10.0 + CUSTOM0.x * 0.1;
		float k = max(bk2.y - 0.26 * x, 0.0) / 0.74;
		cutk = k;
		float t = k * 0.80;
		float fall = smoothstep(0.02, 0.45, k);
		float r1 = bk_h(CUSTOM0.w + inst.a * 7.0), r2 = bk_h(CUSTOM0.w * 1.7 + inst.a * 3.0);
		vec3 q = VERTEX - vec3(CUSTOM0.x, -0.5, 0.0);
		float a = -(0.25 + 0.95 * s) * fall - t * 3.0 * (r1 - 0.2) * smoothstep(0.35, 1.0, k);      // each leans on the next
		mat3 m = bk_rot(normalize(vec3(0.0, 0.25 * (r2 - 0.5), 1.0)), a) * bk_rot(vec3(0.0, 1.0, 0.0), 0.7 * fall);
		q = m * (q * (1.0 - smoothstep(0.72, 1.0, k)));
		bn = normalize(m * bn);
		VERTEX = vec3(CUSTOM0.x * (1.0 + 1.6 * fall), -0.5, 0.0) + q + vec3(0.5 * fall + 2.4 * t * r1, 3.4 * t * (0.5 + r2) - 17.0 * t * t, 0.9 * fall + 3.0 * t);
		VERTEX.y += 0.10 * sin(clamp(k * 9.0, 0.0, 3.1416));
	}
	VERTEX = morph_shape(block_weld(VERTEX, op), at);
	NORMAL = bn;
	bk_light.a = CUSTOM1.x * dying;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}

// grains of rice: xy which way this place on one leans, z how high (0 between them)
vec3 rice(vec2 p) {
	p *= 7.5;
	vec2 i0 = floor(p);
	vec3 best = vec3(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 i = i0 + vec2(float(x), float(y));
		float h = ihash(i), a = h * 6.2832 * 3.0;
		vec2 e = p - i - 0.5 - 0.35 * vec2(sin(h * 47.0), cos(h * 83.0));
		vec2 d = vec2(cos(a), sin(a));
		vec2 q = vec2(dot(e, d) / 0.80, dot(e, vec2(-d.y, d.x)) / 0.42);
		float z = 1.0 - dot(q, q);
		z = z > 0.0 ? sqrt(z) * (0.75 + 0.25 * fract(h * 13.0)) : 0.0;
		if (z > best.z) best = vec3(d * q.x * 0.5 + vec2(-d.y, d.x) * q.y, z);
	}
	return best;
}
// a squeezed dab: how high it stands
float dab(vec2 p) {
	float r = length(p), a = atan(p.y, p.x);
	float t = cos(a * 6.0 + r * 15.0);
	float u = r / (0.265 * (1.0 + 0.10 * t));
	return max(1.0 - u * u, 0.0) * 0.26 + 0.045 * t * smoothstep(1.0, 0.75, u) * smoothstep(0.10, 0.45, u) + 0.16 * exp(-r * r * 130.0);
}
void fragment() {
	vec3 col = inst.rgb;
	float sd = inst.a * 57.0;
	ivec3 place = block_place(inst.a);
	vec2 tq = face_uv(op + bk_org, on);
	float front = step(0.6, on.z);
	float px = fwidth(op.x) + fwidth(op.y) * 0.5 + 0.0004;
	vec2 p = op.xy;
	vec3 b = body_at(p, 0.20);
	bool flat_ = bk_who == 2;
	float wob = (vnoise(tq * 3.1 + 9.0) - 0.5) * 0.05;
	int kd = bk_kind;
	bool wall = kd == 3 || kd == 6;                                  // wrapped in nori, not lying on rice
	float cover = wall ? 0.0 : 0.115;                                // how much of the rice shows round it
	float d = b.z + cover + wob * (wall ? 0.0 : 1.0);                    // from the topping's edge, minus inside
	float top = smoothstep(px, -px, d);
	vec3 n = vec3(0.0, 0.0, 1.0);
	vec3 c = vec3(1.0);
	float gloss = 0.0, own = 0.0, rough = 0.5;
	// the rice under it
	vec3 rc = rice((op + bk_org).xy + (front > 0.5 ? vec2(0.0) : op.zz * vec2(1.3, 1.1)));
	vec3 riceb = mix(vec3(0.46, 0.40, 0.33), vec3(1.0, 0.97, 0.90), smoothstep(0.05, 0.75, rc.z));
	vec3 ricen = normalize(vec3(rc.xy * 0.9 + b.xy * smoothstep(-0.12, 0.0, b.z) * 0.9, 0.9));
	// -- what lies on it
	bool up = bk_has(bk.y, 1) || bk_has(bk.y, 2);
	vec2 al = up ? vec2(tq.y, p.x) : vec2(tq.x, p.y);              // along a straight piece, and across it
	float round_ = smoothstep(-0.26, 0.0, d);                        // its edge goes down to the rice
	vec2 lean = b.xy * round_ * round_ * 1.7;
	vec3 deep = col * col * 0.75 + col * 0.12;
	if (kd == 0) {                                                 // salmon: lines of fat, bent like a row of birds
		float v = al.x * 2.35 + 1.5 * sqrt(al.y * al.y + 0.004) + 0.16 * sin(tq.x * 5.0 + tq.y * 3.0);
		float f = fract(v) - 0.5;
		float ln = smoothstep(0.17 + px * 2.0, 0.05, abs(f));
		c = mix(col * vec3(1.05, 0.95, 0.92), vec3(1.0, 0.80, 0.74), ln * 0.92);
		c *= 0.86 + 0.20 * vnoise(vec2(al.y * 26.0, al.x * 3.0));
		lean += (up ? vec2(0.0, 1.0) : vec2(1.0, 0.0)) * f * -0.40 * smoothstep(0.5, 0.2, abs(f));
		gloss = 1.0;
	} else if (kd == 1) {                                          // mackerel: a dark blue back with its scribbles, a silver belly, chives
		vec2 m = body_mid(p);
		float y = m.y + 0.10 * sin(m.x * 3.0 + 1.0) + 0.05;
		float back_ = smoothstep(-0.42, 0.34, y);
		float sc = abs(fract(m.x * 2.7 + 0.42 * sin(m.y * 9.0 + sin(m.x * 5.0) * 1.4) + 0.3 * vnoise(m * 6.0)) - 0.5);
		vec3 silver = mix(vec3(0.62, 0.74, 0.88), col, 0.34);
		c = mix(silver * (0.80 + 0.35 * vnoise(vec2(m.x * 3.0, m.y * 30.0))), col * 1.05, back_);
		c = mix(c, vec3(0.012, 0.03, 0.085), smoothstep(0.17 + px, 0.10, sc) * smoothstep(-0.22, 0.02, y) * 0.9);
		c += vec3(0.75, 0.55, 0.85) * exp(-pow((y + 0.30) * 13.0, 2.0)) * 0.22;       // the sheen where they meet
		lean += vec2(0.0, 0.35) * exp(-pow((y + 0.20) * 6.0, 2.0));
		gloss = 1.25;
		vec2 w = m - vec2(0.03, 0.02);                                   // wasabi, squeezed out of a bag: ridges that wind up to a tip
		float sh = length((w - vec2(0.045, -0.060)) * vec2(1.0, 1.1));
		c *= 1.0 - 0.55 * smoothstep(0.34, 0.20, sh);
		if (length(w) < 0.33) {
			float h = dab(w), e = 0.010 + px * 0.5;
			vec2 g = -vec2(dab(w + vec2(e, 0.0)) - h, dab(w + vec2(0.0, e)) - h) / e;
			float in_ = smoothstep(0.0, 0.05 + px, h);
			vec3 wc = mix(vec3(0.10, 0.30, 0.035), vec3(0.46, 0.74, 0.17), clamp(0.35 + 1.6 * h + dot(g, vec2(-0.16, 0.22)), 0.0, 1.0));
			c = mix(c, wc, in_);
			lean = mix(lean, clamp(g * 0.55, vec2(-1.1), vec2(1.1)), in_);
			gloss *= 1.0 - 0.72 * in_;
		}
	} else if (kd == 2) {                                          // omelette: rolled in layers, browned; a belt of nori over it
		float lay = abs(fract(b.z * 9.0 + 0.4 * vnoise(tq * 4.0)) - 0.5);
		float brown = smoothstep(0.50, 0.75, fbm(tq * 2.6 + 4.0));
		c = mix(col, vec3(0.85, 0.36, 0.05), brown * 0.38) * (0.93 + 0.12 * vnoise(tq * 17.0));
		c = mix(c, vec3(1.0, 0.90, 0.55), smoothstep(0.20, 0.05, lay) * 0.35 * smoothstep(-0.40, -0.05, b.z));
		vec2 pg = tq * 13.0;
		c *= 1.0 - 0.22 * step(0.80, ihash(floor(pg))) * smoothstep(0.35, 0.15, length(fract(pg) - 0.5));
		gloss = 0.55;
		bool vert = (place.y & 3) != 0;
		float x = vert ? p.x : p.y;
		float edge = 0.185 + 0.012 * sin((vert ? tq.y : tq.x) * 31.0);
		float belt = place.x < 2 || bk.y < 0.5 ? smoothstep(edge + px, edge - px, abs(x)) : 0.0;
		c *= 1.0 - 0.40 * smoothstep(0.10, 0.0, abs(x) - edge) * (place.x < 2 || bk.y < 0.5 ? 1.0 : 0.0) * (1.0 - belt);
		vec2 cr = tq * vec2(27.0, 21.0);
		c = mix(c, vec3(0.012, 0.030, 0.020) + vec3(0.05, 0.10, 0.06) * vnoise(cr) * vnoise(cr * 0.31), belt);
		lean += (vert ? vec2(1.0, 0.0) : vec2(0.0, 1.0)) * (x / edge) * 0.35 * belt;
		gloss = mix(gloss, 0.5, belt);
		cover = mix(cover, 0.05, belt);
		top = max(top, belt * smoothstep(px, -px, b.z + 0.03));       // (it goes round the rice as well)
	} else if (kd == 3) {                                          // rolls: a sheet of nori, rice, what is in the middle
		float r = length(p * vec2(1.0, 1.0)), an = atan(p.y, p.x);
		float rr = pow(pow(abs(p.x), 2.7) + pow(abs(p.y), 2.7), 1.0 / 2.7);
		vec3 nori = col * 0.30 + vec3(0.0, 0.012, 0.010);
		nori *= 0.65 + 0.75 * vnoise(tq * vec2(29.0, 23.0)) * vnoise(tq * 9.0);
		c = nori;
		lean = b.xy * smoothstep(-0.13, 0.0, b.z) * 1.5 - vec2(cos(an), sin(an)) * smoothstep(0.045, 0.0, abs(rr - 0.405)) * 0.9;
		gloss = 0.6;
		float in_ = smoothstep(0.392 + px, 0.392 - px, rr);
		c = mix(c, riceb, in_);
		lean = mix(lean, rc.xy * 0.8 + vec2(cos(an), sin(an)) * smoothstep(0.26, 0.39, rr) * 0.8, in_);
		gloss = mix(gloss, 0.25, in_);
		c *= 1.0 - 0.45 * in_ * smoothstep(0.34, 0.40, rr);
		// a stick of cucumber, one of something pink, a leaf
		vec2 q = vec2(cos(sd), sin(sd));
		vec2 m = mat2(vec2(q.x, q.y), vec2(-q.y, q.x)) * p;
		float f1 = max(abs(m.x + 0.06) - 0.125, abs(m.y) - 0.165);
		float f2 = length(max(abs(m - vec2(0.135, 0.02)) - vec2(0.03, 0.10), 0.0)) - 0.035;
		float o1 = smoothstep(px, -px, f1), o2 = smoothstep(px, -px, f2);
		vec3 cu = mix(mix(col, vec3(0.75, 1.0, 0.75), 0.45), col * 0.65, smoothstep(-0.055, -0.01, f1));
		c *= 1.0 - 0.4 * smoothstep(0.05, 0.0, min(f1, f2)) * in_;
		c = mix(c, cu * (0.85 + 0.2 * vnoise(tq * 22.0)), o1);
		c = mix(c, vec3(1.0, 0.30, 0.34), o2);
		lean = mix(lean, m * 0.8, max(o1, o2));
		gloss = mix(gloss, 1.0, max(o1, o2));
		top = 1.0;
	} else if (kd == 4) {                                          // a tentacle: suckers along the middle of it, two and two
		c = mix(col, deep, smoothstep(0.3, 0.75, vnoise(tq * 5.0)) * 0.55);
		c = mix(c, mix(col, vec3(1.0, 0.92, 0.98), 0.72), smoothstep(-0.16, -0.33, d));     // pale underneath, purple at its skin
		vec2 g = fract(p * 2.0 + 0.5 * step(0.5, 0.0)) - 0.5;
		vec2 gi = floor(p * 2.0);
		float big = 0.31 + 0.05 * sin(gi.x * 3.0 + gi.y * 5.0 + sd);
		float r = length(g);
		float ring = smoothstep(0.12, 0.04, abs(r - big + 0.04));
		c = mix(c, vec3(1.0, 0.95, 0.99), ring * 0.95);
		c = mix(c, deep * 0.8, smoothstep(big - 0.08, big - 0.20, r) * 0.9);
		c *= 1.0 - 0.30 * smoothstep(0.12, 0.0, abs(r - big - 0.06));
		lean += g / max(r, 0.02) * (r - big + 0.04) * 6.0 * smoothstep(0.16, 0.06, abs(r - big + 0.04));
		gloss = 1.0;
	} else if (kd == 5) {                                          // avocado: slices laid one over the next
		float v = (tq.x * 0.86 + tq.y * 0.62) * 2.5 + 0.25 * sin((tq.y - tq.x) * 2.2);
		float f = fract(v);
		vec3 pale = mix(col, vec3(0.95, 1.0, 0.50), 0.62);
		c = mix(pale, col, smoothstep(0.35, 0.95, f));
		c = mix(c, vec3(0.05, 0.16, 0.02) + col * 0.12, smoothstep(0.90 - px * 2.0, 0.93, f));      // the rind
		c *= 1.0 - 0.45 * smoothstep(0.16, 0.0, f);
		c = mix(c, col * 0.45, smoothstep(-0.075, -0.015, d) * 0.8);
		lean += vec2(0.62, 0.45) * (f - 0.35) * 0.55;
		gloss = 0.7;
	} else {                                                       // roe: every one a lamp of its own, in a wall of nori
		float br = 9.0, h = 0.0;
		vec2 e = vec2(0.0);
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 i = vec2(0.0, floor(tq.y * 3.46) + float(y));
			float sh = 0.5 * mod(i.y, 2.0);
			i.x = floor(tq.x * 3.0 + sh) + float(x);
			float q = ihash(i + 17.0);
			vec2 at = vec2(i.x + 0.5 - sh, i.y + 0.5) + 0.16 * vec2(sin(q * 40.0), cos(q * 67.0));
			vec2 w = (tq * vec2(3.0, 3.46) - at) * vec2(1.0, 0.866);
			float l = length(w) * (0.94 + 0.12 * q);
			if (l < br) { br = l; e = w; h = q; }
		}
		float in_ = smoothstep(0.60 + px * 3.0, 0.56, br);
		float bulge = sqrt(max(1.0 - br * br / 0.36, 0.0));
		c = mix(deep * 0.16, mix(col * vec3(0.62, 0.20, 0.05), col * vec3(1.0, 0.72, 0.5), bulge), in_);
		c += vec3(1.0, 0.42, 0.06) * smoothstep(0.25, 0.60, dot(e, vec2(0.45, -0.75)) + 0.30 * bulge) * in_ * 0.55;        // the light gathers at the far side
		c = mix(c, col * vec3(0.75, 0.16, 0.05), smoothstep(0.19, 0.10, length(e + vec2(0.10, -0.06))) * 0.75);
		lean = e * 1.9 * in_;
		own = 0.42 * in_ * (0.35 + 0.65 * bulge);
		gloss = 1.6;
		float w = smoothstep(-0.115 - px, -0.115 + px, b.z);
		vec3 nori = vec3(0.020, 0.035, 0.024) + col * 0.035;
		nori *= 0.6 + 0.9 * vnoise(tq * vec2(29.0, 23.0));
		c *= 1.0 - 0.55 * smoothstep(-0.20, -0.115, b.z) * (1.0 - w);
		c = mix(c, nori, w);
		lean = mix(lean, b.xy * (b.z + 0.055) * 18.0, w);
		gloss = mix(gloss, 0.7, w);
		own *= 1.0 - w;
		top = 1.0;
	}
	// the topping on the rice, and its shadow
	if (!wall) {
		vec3 rr = riceb * (1.0 - 0.60 * smoothstep(0.10, 0.0, d)) ;
		c = mix(rr, c, top);
		gloss *= top;
		n = normalize(mix(ricen, vec3(lean, 1.0), top));
	} else n = normalize(vec3(lean, 1.0));
	if (front < 0.5) {                                             // round its sides: the rice, and what lies on it thick
		float z = op.z;
		n = on;
		float over = smoothstep(0.19 - px, 0.19 + px, z + wob);
		vec3 side = wall ? vec3(0.02, 0.04, 0.03) + col * (kd == 3 ? 0.22 : 0.05) : mix(riceb * (0.8 + 0.2 * on.y), mix(col, deep, smoothstep(0.5, 0.25, z)), over);
		if (kd == 2 && place.x < 2) side = mix(side, vec3(0.02, 0.04, 0.025), step(abs(on.y) > 0.5 ? abs(p.x) : abs(p.y), 0.185) * step(0.5, (place.y & 3) != 0 ? abs(on.y) : abs(on.x)));
		c = side;
		gloss = wall ? 0.4 : over * 0.8;
		own = 0.0;
	} else NORMAL = RELIEF(n);
	// wet: two lamps lie in it, whatever hangs over the counter
	vec3 h1 = normalize(vec3(-0.34, 0.58, 0.92)), h2 = normalize(vec3(0.52, 0.30, 0.95));
	float g1 = pow(max(dot(n, h1), 0.0), 70.0), g2 = pow(max(dot(n, h2), 0.0), 34.0);
	float sweep = exp(-pow((p.x + bk_org.x * 0.0 + (op + bk_org).x * 0.22 + (op + bk_org).y * 0.10 - 6.0 * (fract(clock * 0.07) - 0.4)) * 2.2, 2.0));
	vec3 EMI = c * (0.20 + 0.05 * heat * beat * 0.5 + own * (0.75 + 0.18 * heat)) + vec3(1.0, 0.94, 0.84) * gloss * (g1 * 0.75 + g2 * 0.16 + sweep * 0.030);
	vec3 ALB = c * 0.88;
	ROUGHNESS = mix(0.85, 0.24, clamp(gloss, 0.0, 1.0));
	SPECULAR = mix(0.2, 0.6, clamp(gloss, 0.0, 1.0));
	// seared at its edges when it goes all out
	if (heat > 1.2) EMI += vec3(1.0, 0.36, 0.06) * smoothstep(-0.16, 0.0, b.z) * (heat - 1.2) * 0.16 * (0.6 + 0.4 * sin(clock * 7.0 + tq.x * 5.0 + tq.y * 7.0)) * front;
	if (dying > 0.5) {
		if (bk_light.a > 0.5) {                                        // where it was cut: the fish over the rice
			float o = smoothstep(0.16, 0.20, op.z);
			ALB = mix(riceb, col, o);
			EMI = ALB * 0.4;
		}
		EMI += vec3(1.0, 0.97, 0.9) * 2.2 * exp(-cutk * 26.0) * step(0.0005, cutk);
	}
	block_fire(ALB, EMI, tq, sd, smoothstep(-0.3, 0.0, b.z), armed * step(0.9, piece));
	EMI += col * piece * 0.10;
	EMI = mix(EMI, inst.rgb * 1.6 + 0.35, turn * 0.8);
	block_even(ALB, EMI);
	block_end(ALB, EMI, op, on);
	ALBEDO = ALB;
	EMISSION = EMI;
}
