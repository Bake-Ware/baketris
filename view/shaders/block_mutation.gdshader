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
	float k = 0.070 + 0.014 * heat;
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

// one thick cable: across it (-1..1), along it, how far it still is to where it goes into the flesh (< 0: it is under it)
vec3 cable(vec2 p, float dir, float gap, float r, float sd) {
	vec2 d = vec2(cos(dir), sin(dir));
	float u = dot(p, d), v = dot(p, vec2(-d.y, d.x)) + 0.24 * sin(u * 1.05 + sd * 5.0);
	float i = floor(v / gap), h = ihash(vec2(i, sd * 31.0));
	float x = (v / gap - i - 0.5 - (h - 0.5) * 0.45) * gap / r;
	return vec3(x, u, h > 0.86 ? -9.0 : (sin(u * 0.95 + h * 40.0) + 0.22) / 0.95);
}
void fragment() {
	vec3 col = inst.rgb;
	vec2 tq = face_uv(op + bk_org, on);
	vec3 oq = block_in(op);
	float rim = max(abs(oq.x), abs(oq.y));                                             // 0.5 at its skin
	float fi = float(bk_kind), px = fwidth(tq.x) + fwidth(tq.y);
	vec2 light = vec2(-0.55, 0.83);
	// muscle: thick strands that run with the body, fanning, sunk into swollen skin here and there
	float dir = 0.35 + fi * 0.83 + 0.45 * sin(tq.x * 0.55 + tq.y * 0.42 + fi);
	vec2 al = vec2(cos(dir), sin(dir)), ac = vec2(-al.y, al.x);
	float u = dot(tq, al), v = dot(tq, ac) + 0.13 * sin(u * 1.9 + fi * 2.0 + 0.35 * sin(clock * 0.9 + heat_t * 0.5)) + 0.07 * sin(clock * 1.3 + heat_t * 0.8 + u * 1.2);
	float per = 0.50 + 0.05 * sin(fi * 2.4), xs = (fract(v / per) - 0.5) * 2.0, sid = floor(v / per);
	float skin = smoothstep(0.40, 0.62, vnoise(tq * 0.62 + fi * 5.0));                 // 1: smooth, tight skin over it
	float belly = sin(u * 1.5 + sid * 2.3 + fi);
	vec2 nrm = ac * xs * abs(xs) * 1.15 * (1.0 - 0.80 * skin) + al * belly * 0.20;
	vec2 q = tq * 0.85 + fi * 9.0; float h0 = vnoise(q);
	nrm -= (vec2(vnoise(q + vec2(0.12, 0.0)), vnoise(q + vec2(0.0, 0.12))) - h0) / 0.12 * 0.75;       // big soft swellings
	float metal = 0.0, seam = 0.0;
	vec3 base = mix(col, col * vec3(1.05, 0.88, 0.92) + 0.015, skin) * (0.94 + 0.12 * h0);
	float furrow = smoothstep(0.80 - px * 1.5, 0.97, abs(xs)) * (1.0 - skin);          // between two strands, thick and thin as a brush draws it
	float ink = furrow * smoothstep(-0.55, 0.35, belly + 0.3 * xs);
	// a vein over the skin
	float vein = abs(vnoise(tq * 1.5 + vec2(fi * 7.0, 3.0)) - 0.5);
	base = mix(base, col * col * 0.7 + vec3(0.09, 0.0, 0.03), smoothstep(0.030 + px * 0.3, 0.012, vein) * skin * 0.85);
	// one thick cable or a steel spine, that goes in and comes out again
	vec3 hs = cable(tq, dir * 0.0 + 1.1 + fi * 0.83, 1.75, 0.155, fi);
	float ax_ = abs(hs.x), c_ = hs.z;
	if (c_ > -0.30 && ax_ < 2.0) {
		vec2 d = vec2(cos(1.1 + fi * 0.83), sin(1.1 + fi * 0.83)), dc = vec2(-d.y, d.x);
		float lip = length(vec2(ax_, min(c_ - 0.02, 0.0) / 0.155));                      // round its end: a swollen lip of flesh
		if (lip < 1.0 && c_ > 0.0) {
			bool steel = fract(fi * 0.5) < 0.25;
			float rib = fract(hs.y * (steel ? 3.6 : 8.0) + hs.x * hs.x * 0.22);
			nrm = dc * hs.x * 1.15; metal = 1.0;
			if (steel) { base = mix(vec3(0.36, 0.38, 0.45), col, 0.22); nrm += d * (rib - 0.5) * 1.3 * step(0.16, rib); ink = max(smoothstep(0.17 + px * 2.0, 0.12, rib), smoothstep(0.86, 0.94, ax_)); }
			else { base = mix(vec3(0.17, 0.17, 0.23), col, 0.18); ink = max(smoothstep(0.26, 0.10, abs(rib - 0.5) * 2.0) * 0.55, smoothstep(0.84, 0.94, ax_)); }
			ink = max(ink, smoothstep(0.16, 0.02, c_) * 0.85);                              // the dark it goes into
		} else {
			float e = smoothstep(1.85, 1.0, lip);
			if (c_ < 0.16) { nrm = mix(nrm, dc * sign(hs.x) * (lip - 1.40) * 3.4 * step(1.0, ax_) + d * -0.5 * step(ax_, 1.0), e); base = mix(base, mix(col, vec3(1.0, 0.72, 0.64), 0.30), e * 0.8); }
			ink = max(ink * (1.0 - e), smoothstep(1.16, 1.0, lip) * 0.95 + 0.45 * smoothstep(1.7, 1.0, lip) * step(0.0, dot(dc * hs.x, -light)));
		}
	}
	// here and there a port let into it, lit from inside: its beat is the music's
	vec2 pc = floor(tq * 0.5); float ph_ = ihash(pc * 3.0 + fi * 5.0);
	if (ph_ < 0.34 && bk_who < 2 && dying < 0.5) {
		vec2 c = tq - (pc + 0.5 + (vec2(fract(ph_ * 47.0), fract(ph_ * 89.0)) - 0.5) * 0.5) * 2.0; float r = length(c);
		if (r < 0.34) { const float R = 0.23; ink = max(1.0 - smoothstep(0.018, 0.018 + px, abs(r - R)), 1.0 - smoothstep(0.012, 0.012 + px, abs(r - R * 0.62)));
			if (r < R) { metal = 1.0; base = mix(vec3(0.40, 0.42, 0.50), col, 0.25); nrm = c / max(r, 0.01) * (r - R * 0.80) * 9.0; if (r < R * 0.62) { float core = smoothstep(R * 0.55, 0.0, r); base = mix(vec3(0.02), mix(col, vec3(1.0, 0.9, 0.8), 0.5) * 1.5, step(0.45 - 0.25 * beat - 0.05 * heat, core)); nrm = vec2(0.0); seam = core; } }
			else nrm = mix(c / r * 1.1, nrm, smoothstep(R, 0.34, r)); }
	}
	// the whole body is round: towards its skin it turns away
	vec2 out_ = sign(op.xy) * pow(smoothstep(vec2(0.06), vec2(0.5), abs(oq.xy)), vec2(1.5)); nrm *= 1.0 - 0.55 * smoothstep(0.30, 0.5, rim);
	if (abs(on.z) < 0.7) out_ = on.xy;
	if (dying > 0.5) { nrm = nrm * 0.15 + normalize(on).xy * 1.7; out_ = vec2(0.0); metal = 0.0; ink *= 0.4; base = mix(col, vec3(0.62, 0.12, 0.14), 0.25); seam = 0.0; }
	nrm += out_ * 1.75;
	vec3 n3 = normalize(vec3(nrm, 0.80));                                                // (round: the edge between light and shadow is a curve)
	float lam = dot(n3, normalize(vec3(light * 1.05, 0.62))) * 1.02 - 0.06 + 0.16 * (lift - 0.4);
	// three tones, as the paint pots stand, and hard edges between them; dark where it goes in under its neighbour
	float mid_ = smoothstep(0.30, 0.30 + px * 1.5, lam), deep = smoothstep(-0.02, -0.02 - px * 1.5, lam);
	vec3 shade = base * mix(vec3(0.42, 0.24, 0.44), vec3(0.26, 0.28, 0.42), metal);
	vec3 c = mix(mix(shade, shade * 0.45, deep), base, mid_);
	c = mix(c, mix(base * 1.25, vec3(1.0, 0.93, 0.84), metal > 0.5 ? 0.45 : 0.16) + 0.02, smoothstep(0.80, 0.80 + px * 1.5, lam));
	// wet: a hard glint that slides as it breathes
	float gl = dot(n3, normalize(vec3(-0.42 + 0.16 * sin(clock * 0.7 + tq.y * 0.4), 0.52 + 0.12 * cos(clock * 0.6 + tq.x * 0.4), 0.74)));
	c = mix(c, vec3(1.0, 0.97, 0.94), smoothstep(0.978, 0.978 + px * 0.25, gl) * (1.0 - furrow) * mix(0.80, 0.9, metal) * step(seam, 0.0));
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
