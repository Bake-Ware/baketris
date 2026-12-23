shader_type spatial;
render_mode cull_back, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a a seed
varying flat float turn;
varying vec3 op;
varying vec3 on;
varying float lift;           // how far it bulges here
// Flesh, tendons, hoses and steel grown into each other, drawn as cel animation is: flat tones, a hard edge between light and
// shadow, ink where two things meet. Everything a corner does is one field over the whole well, so that two bodies that lie side by
// side grow into each other along a crooked seam and no gap opens between them. It breathes, and swells with the energy.
global uniform vec4 gust;     // x a thing has landed (1, going), yz where

vec3 grow(vec3 w, float loose) {
	float t = clock * 0.55 + heat_t * 0.35;
	vec2 a = vec2(sin(w.y * 2.7 + t + 1.3 * sin(w.x * 1.7 - t * 0.6)), cos(w.x * 2.9 - t * 0.8 + 1.4 * sin(w.y * 1.9 + t * 0.5)));
	vec2 b = vec2(sin(w.y * 6.1 - t * 1.3 + w.x * 2.0), cos(w.x * 5.7 + t * 1.1 - w.y * 2.2));
	float near = gust.x * exp(-0.16 * dot(w.xy - gust.yz, w.xy - gust.yz));
	float k = 0.052 + 0.012 * heat;
	return vec3((a * k + b * 0.026) * loose, 0.0) + vec3(sin(clock * 38.0 + w.y * 3.0), cos(clock * 33.0 + w.x * 3.0), 0.0) * near * 0.05;
}
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	vec3 mid = MODEL_MATRIX[3].xyz;
	vec3 w = op + bk_org;
	float throb = 0.5 + 0.5 * sin(w.x * 2.1 + w.y * 1.6 - (clock * 2.6 + heat_t * 1.4));
	lift = vnoise(w.xy * 1.9 + 7.0) * 0.6 + throb * (0.25 + 0.12 * heat);
	vec3 v = block_weld(VERTEX, op);
	if (bk_who < 2 && dying < 0.5) {
		// free at the well's own walls and floor, where nothing gives
		vec3 q = bk_who == 1 ? w : mid + op;
		float loose = bk_who == 1 ? 1.0 : smoothstep(5.0, 4.6, abs(q.x)) * smoothstep(0.0, 0.4, q.y);
		v += grow(w, loose);
		v.z += lift * 0.10 * step(0.2, op.z);
	}
	if (dying > 0.5) {                                  // it outgrows itself: swells in lumps, splits, and the lumps are flung out, still growing
		float k = bk2.y;
		float r1 = bk_h(CUSTOM0.w + inst.a * 7.0 + 0.13), r2 = bk_h(CUSTOM0.w * 1.7 + inst.a * 3.0 + 0.71), r3 = bk_h(CUSTOM0.w * 2.3 + inst.a * 5.0 + 0.37);
		float up = smoothstep(0.0, 0.42, k), out_ = max(k - 0.34 - 0.10 * r1, 0.0);
		vec3 c = CUSTOM0.xyz, d = v - c;
		vec3 dir = normalize(c + (vec3(r1, r2, r3) - 0.5) * 0.9 + vec3(0.0, 0.0, 0.5));
		float s = (1.0 + 0.55 * up * (0.6 + r2) + 0.9 * out_) * (1.0 - smoothstep(0.72, 1.0, k));
		float round_ = smoothstep(0.1, 0.5, k);
		d = mix(d, normalize(d + 0.0001) * 0.20, round_ * 0.75);
		vec3 wob = vec3(sin(k * 46.0 + r1 * 9.0), cos(k * 41.0 + r2 * 9.0), 0.0) * 0.05 * up;
		v = c * (1.0 + 0.85 * up) + d * s + wob + dir * out_ * (6.0 + 8.0 * r3) + vec3(mid.x * 0.5 * out_, 3.0 * out_ - 15.0 * out_ * out_, 2.6 * up);
	}
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	bk_light.a = CUSTOM1.x * dying;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}

// a bundle of hoses running through it: across one (-1..1), how far along, which; x > 1: none here
vec3 hose(vec2 p, float dir, float gap, float r, float sd) {
	vec2 d = vec2(cos(dir), sin(dir));
	float u = dot(p, d), v = dot(p, vec2(-d.y, d.x));
	v += 0.20 * sin(u * 1.55 + sd * 5.0) + 0.09 * sin(u * 3.7 + sd * 11.0 + clock * 0.7);
	float i = floor(v / gap);
	float h = ihash(vec2(i, sd * 31.0));
	float x = (v / gap - i - 0.5 - (h - 0.5) * 0.4) * gap / (r * (0.65 + 0.7 * h));
	return vec3(h > 0.80 ? 9.0 : x, u, h);
}
float bulge(vec2 p) { return vnoise(p) * 0.82 + vnoise(p * 2.1 + 11.0) * 0.18; }
void fragment() {
	vec3 col = inst.rgb;
	vec2 tq = face_uv(op + bk_org, on);
	vec3 oq = block_in(op);
	float rim = max(abs(oq.x), abs(oq.y));                                             // 0.5 at its skin
	float sd = floor(bk_org.x * 0.0) + float(bk_kind);
	// what each colour is made of (so that they are told apart by more than colour): how much steel, how thick its hoses, which way
	float fi = float(bk_kind);
	float slant = 0.5 + fi * 0.77;
	vec2 light = vec2(-0.55, 0.83);
	// flesh: it bulges, in big soft lumps with smaller ones on them; folds between, drawn where they turn from the light
	vec2 q = tq * 1.55 + fi * 9.0 + 0.10 * vec2(sin(tq.y * 4.0 + clock * 0.6), cos(tq.x * 4.3 - clock * 0.5));
	float e_ = 0.09;
	float h0 = bulge(q);
	vec2 gr = (vec2(bulge(q + vec2(e_, 0.0)), bulge(q + vec2(0.0, e_))) - h0) / e_;
	vec2 nrm = -gr * 1.25;                                                              // which way it leans here
	float px = fwidth(tq.x) + fwidth(tq.y);
	float ah = h0;
	float cr = h0 - 0.40;
	float ink = smoothstep(0.022 + px * 0.6, 0.006, abs(cr) / max(length(gr), 0.35)) * smoothstep(-0.10, 0.35, dot(gr, light));
	float metal = 0.0, wet = 1.0, seam = 0.0;
	vec3 base = col * (0.86 + 0.30 * ah);
	// a vein or two over the lumps
	float vein = abs(vnoise(tq * 2.6 + vec2(fi * 7.0, 3.0)) - 0.5);
	base = mix(base, col * col * 0.75 + vec3(0.10, 0.0, 0.02), smoothstep(0.045 + px * 0.4, 0.015, vein) * 0.8);
	// a plate of steel let into it, bolted, with a port in it that something comes out of
	vec2 pc = floor(tq * 0.5 + 0.5 * ihash(vec2(floor(tq.y * 0.5), fi)));
	vec2 pf = tq * 0.5 + vec2(0.5 * ihash(vec2(floor(tq.y * 0.5), fi)), 0.0) - pc - 0.5;
	pf *= 2.0;
	float ph_ = ihash(pc * 3.0 + fi * 5.0);
	if (ph_ < 0.62 && bk_who < 2) {
		vec2 c = pf - (vec2(fract(ph_ * 17.0), fract(ph_ * 29.0)) - 0.5) * 0.7;
		float r = length(c), R = 0.30 + 0.12 * fract(ph_ * 41.0);
		float an = atan(c.y, c.x);
		if (r < R + 0.05) {
			ink = smoothstep(0.035, 0.05 + px, r - R + 0.05) ;
			ink = 1.0 - smoothstep(px, 0.0, abs(r - R - 0.02) - 0.03);
			ink = max(1.0 - smoothstep(0.02, 0.02 + px, abs(r - R - 0.02)), 1.0 - smoothstep(0.012, 0.012 + px, abs(r - R * 0.56)));
			metal = 1.0;
			base = mix(vec3(0.34, 0.36, 0.42), col, 0.30);
			nrm = r > R * 0.56 ? c / max(r, 0.01) * (r - R * 0.78) * 7.0 : -c / R * 1.5;
			float bolt = abs(fract(an / 6.2832 * 6.0) - 0.5) / 3.0 * 6.2832 * r;
			if (r > R * 0.56) ink = max(ink, smoothstep(0.045 + px, 0.03, length(vec2(bolt, r - R * 0.79))));
			else {                                      // the port, lit from inside: its beat is the piece's
				float core = smoothstep(R * 0.50, 0.0, r);
				base = mix(vec3(0.02), mix(col, vec3(1.0, 0.9, 0.8), 0.45) * 1.6, step(0.42 - 0.22 * beat - 0.05 * heat, core));
				nrm = vec2(0.0);
				seam = core;
			}
		}
	}
	// hoses and tendons over all of that
	for (int k = 0; k < 2; k++) {
		float fk = float(k);
		vec3 hs = hose(tq + fk * 3.3, slant + fk * 1.25, 0.86 + 0.25 * fk, 0.135 - 0.035 * fk, fi + fk * 3.0);
		float w = 1.0 + px / 0.12;
		if (abs(hs.x) < w + 0.22) {
			float edge = smoothstep(1.0 - px * 6.0, 1.0, abs(hs.x));
			float is_ = step(abs(hs.x), w);
			if (is_ > 0.5) {
				vec2 d = vec2(cos(slant + fk * 1.25), sin(slant + fk * 1.25));
				nrm = vec2(-d.y, d.x) * hs.x * 1.1;
				bool steel = hs.z > 0.42;
				float rib = fract(hs.y * (steel ? 7.0 : 2.2) + hs.x * hs.x * (steel ? 0.15 : 0.5) - (steel ? 0.0 : clock * 0.25));
				base = steel ? mix(vec3(0.20, 0.21, 0.27), col, 0.22) : mix(col, vec3(1.0, 0.86, 0.74), 0.42);
				metal = steel ? 1.0 : 0.0;
				ink = max(edge, steel ? smoothstep(0.16, 0.08, abs(rib - 0.5)) * 0.75 : smoothstep(0.05, 0.02, abs(rib - 0.5)) * 0.6 * step(0.0, hs.x));
				seam = 0.0;
			} else ink = max(ink, 0.55);                // its shadow on what it lies on
		}
	}
	// the whole body is round: towards its skin it turns away
	vec2 out_ = sign(op.xy) * smoothstep(vec2(0.22), vec2(0.5), abs(oq.xy));
	if (abs(on.z) < 0.7) out_ = on.xy;
	if (dying > 0.5) { nrm = nrm * 0.15 + normalize(on).xy * 1.7; out_ = vec2(0.0); metal = 0.0; ink *= 0.4; base = mix(col, vec3(0.62, 0.12, 0.14), 0.25); seam = 0.0; }
	nrm += out_ * 1.15;
	vec3 n3 = normalize(vec3(nrm, 0.80));                                                // (round: the edge between light and shadow is a curve)
	float lam = dot(n3, normalize(vec3(light * 1.05, 0.62))) * 1.02 - 0.08 + 0.18 * (lift - 0.4);
	// three tones, as the paint pots stand: hard edges between them
	float hi = smoothstep(0.86, 0.86 + px * 1.2, lam), mid_ = smoothstep(0.24, 0.24 + px * 1.5, lam);
	vec3 shade = base * mix(vec3(0.30, 0.20, 0.36), vec3(0.26, 0.28, 0.42), metal);
	vec3 c = mix(shade, base, mid_);
	c = mix(c, mix(base, vec3(1.0, 0.95, 0.88), metal > 0.5 ? 0.75 : 0.45) + 0.05, hi);
	// red light from below and behind, as from the road down there
	float back_l = smoothstep(0.66, 0.66 + px * 2.0, dot(n3, normalize(vec3(0.62, -0.55, 0.10))));
	c = mix(c, vec3(0.95, 0.10, 0.07) * (0.6 + 0.5 * beat) + base * 0.25, back_l * 0.55);
	c += col * seam * (0.4 + 0.5 * beat);
	ink = dying > 0.5 ? max(ink, smoothstep(0.42, 0.30, abs(normalize(on).z))) : max(ink, max(smoothstep(0.440 - px, 0.456, rim) * step(0.5, on.z), 0.75 * step(on.z, 0.5)));      // the outline
	c *= 1.0 - 0.94 * clamp(ink, 0.0, 1.0);
	// hot veins as the energy climbs
	c += mix(col, vec3(1.0, 0.45, 0.3), 0.4) * smoothstep(0.03, 0.0, vein) * max(heat - 1.0, 0.0) * 0.30 * (0.5 + 0.5 * sin(tq.x * 3.0 + tq.y * 4.0 - (clock * 4.0 + heat_t))) * (1.0 - metal);
	c *= 0.90 + 0.05 * heat + piece * 0.10;
	if (dying > 0.5) {
		float k = bk2.y;
		c = mix(c, col * 0.7 + vec3(0.80, 0.55, 0.46), smoothstep(0.14, 0.24, k) * smoothstep(0.40, 0.28, k) * 0.75 * (1.0 - 0.7 * ink));
		c = mix(c, vec3(0.62, 0.03, 0.05) * (0.4 + mid_), smoothstep(0.5, 0.85, k) * 0.5);
	}
	// armed: the piece burns
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) {
		float f = fbm(tq * 3.0 + vec2(inst.a * 57.0, -clock * 3.0));
		vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.70, 0.20), step(0.5, f)) * (1.0 + 0.3 * sin(clock * 14.0));
		c = mix(c, fire, ar * step(0.42, f) * (1.0 - 0.8 * ink));
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = c, emi = vec3(0.0);
	block_end(alb, emi, op, on);
	ALBEDO = alb + emi;
}
