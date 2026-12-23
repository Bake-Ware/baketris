shader_type spatial;
render_mode cull_back, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a its place in its piece
varying flat float turn;
varying flat ivec3 plc;
varying flat ivec2 arms;      // the sides its own pipe runs to, and those it is only coupled to
varying flat float fall;
varying vec3 op;
varying vec3 on;
varying float sheet;          // 1 the pipe, 0 the plate it is mounted on
varying vec3 wpos;
varying flat float midx;
// Pipework. A piece is one run of thick pipe through its blocks: bends, straights, tees; wherever it touches another a coupling joins the
// two. Every kind has its metal or enamel and a fitting of its own (clamps, a gauge, a valve wheel, ribs, bands, rivets, copper), and glass
// let into it, where the goo stands. When a line goes, the goo shoots through it, the pipe is blown off, and what is left runs down.
const vec3 GOO = vec3(0.16, 0.92, 0.05);

// d from the pipe's middle line, which way out, how far from the nearest open end's border
float run(vec2 p, int a, out vec2 dir, out float eb) {
	int n = (a & 1) + ((a >> 1) & 1) + ((a >> 2) & 1) + ((a >> 3) & 1);
	bool v = (a & 3) != 0, h = (a & 12) != 0;
	eb = 9.0;
	if ((a & 1) != 0) eb = min(eb, 0.5 - p.y);
	if ((a & 2) != 0) eb = min(eb, 0.5 + p.y);
	if ((a & 4) != 0) eb = min(eb, 0.5 + p.x);
	if ((a & 8) != 0) eb = min(eb, 0.5 - p.x);
	if (n == 2 && v && h) {
		vec2 c = vec2((a & 8) != 0 ? 0.5 : -0.5, (a & 1) != 0 ? 0.5 : -0.5);
		vec2 q = p - c;
		float l = length(q);
		dir = q / max(l, 0.001) * sign(l - 0.5);
		return abs(l - 0.5);
	}
	vec2 e = p;
	float b = dot(p, p);
	vec2 q;
	if ((a & 1) != 0) { q = vec2(p.x, p.y - max(p.y, 0.0)); if (dot(q, q) < b) { b = dot(q, q); e = q; } }
	if ((a & 2) != 0) { q = vec2(p.x, p.y - min(p.y, 0.0)); if (dot(q, q) < b) { b = dot(q, q); e = q; } }
	if ((a & 4) != 0) { q = vec2(p.x - min(p.x, 0.0), p.y); if (dot(q, q) < b) { b = dot(q, q); e = q; } }
	if ((a & 8) != 0) { q = vec2(p.x - max(p.x, 0.0), p.y); if (dot(q, q) < b) { b = dot(q, q); e = q; } }
	float d = sqrt(b);
	dir = e / max(d, 0.001);
	return d;
}
float size(int kd, float eb, float d_end) {              // how thick it is there
	float r = 0.345;
	r += 0.050 * smoothstep(0.085, 0.070, eb);                          // a collar at every joint
	if (kd == 3) r += 0.020 * sin(eb * 52.0) * step(0.09, eb);          // ribs
	if (kd == 0) r += 0.030 * smoothstep(0.05, 0.04, abs(eb - 0.30));   // a clamp
	return r;
}
// the couplings to those it touches
float couple(vec2 p, int a, out vec2 dir, out float fl) {
	float b = 9.0; fl = 0.0; dir = vec2(0.0, 1.0);
	if ((a & 3) != 0) {
		float s = (a & 1) != 0 && ((a & 2) == 0 || p.y > 0.0) ? 1.0 : -1.0;
		if (p.y * s > 0.0) { b = abs(p.x); dir = vec2(sign(p.x), 0.0); fl = smoothstep(0.405, 0.415, p.y * s); }
	}
	if ((a & 12) != 0) {
		float s = (a & 8) != 0 && ((a & 4) == 0 || p.x > 0.0) ? 1.0 : -1.0;
		if (p.x * s > 0.0) {
			float f = smoothstep(0.405, 0.415, p.x * s);
			if (abs(p.y) - 0.08 * f < b - 0.08 * fl) { b = abs(p.y); dir = vec2(0.0, sign(p.y)); fl = f; }
		}
	}
	return b;
}
float burst(float x) { return 0.06 + abs(x) * 0.030; }                  // when the goo comes to it

void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	plc = block_place(inst.a);
	int all = int(bk.x + 0.5) & 15, own = int(bk.y + 0.5) & 15;
	arms = ivec2(own == 0 ? 12 : own, all & ~own);
	if (own == 0) arms.y &= 3;
	vec3 bn = NORMAL;
	vec3 mid = MODEL_MATRIX[3].xyz;
	sheet = UV2.x;
	midx = mid.x;
	vec3 v = VERTEX;
	fall = 0.0;
	if (sheet < 0.5) {
		if (abs(v.x) > 0.4 && bk_has(bk.y, v.x > 0.0 ? 8 : 4)) v.x = sign(v.x) * 0.5;
		if (abs(v.y) > 0.4 && bk_has(bk.y, v.y > 0.0 ? 1 : 2)) v.y = sign(v.y) * 0.5;
	} else {
		vec2 dir; float eb;
		float d = run(v.xy, arms.x, dir, eb);
		float R = size(bk_kind, eb, 0.0);
		if (dying > 0.5) R += 0.10 * smoothstep(-0.05, 0.05, bk2.y - burst(mid.x + v.x)) * (0.7 + 0.3 * sin(v.x * 9.0 + mid.x * 9.0 - bk2.y * 60.0));
		float z = sqrt(max(R * R - d * d, 0.0));
		if (arms.y != 0) {
			vec2 d2; float fl;
			float b = couple(v.xy, arms.y, d2, fl), r2 = 0.165 + 0.085 * fl;
			z = max(z, sqrt(max(r2 * r2 - b * b, 0.0)));
		}
		v.z = z > 0.0 ? z : -0.06;
	}
	op = v;
	on = bn;
	if (dying > 0.5) {
		float k = bk2.y, at = burst(mid.x);
		float s = bk_h(inst.a + mid.x * 0.13);
		float f = clamp((k - at - 0.16) / 0.55, 0.0, 1.0);
		fall = f;
		if (sheet < 0.5) {                                             // the plate drops off
			float a = f * (2.0 + 3.0 * s) * (s > 0.5 ? 1.0 : -1.0);
			v = v * (1.0 - smoothstep(0.5, 0.9, f));
			v = vec3(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a), v.z) + vec3((s - 0.5) * 4.0 * f, 2.5 * f - 14.0 * f * f, 1.5 * f);
		} else {                                                       // and the goo runs down in strings
			float x = (v.x + mid.x) * 2.6;
			float n = mix(bk_h(floor(x) * 0.31 + 0.2), bk_h(floor(x + 1.0) * 0.31 + 0.2), smoothstep(0.0, 1.0, fract(x)));
			float g = f * f;
			v.y -= g * (0.5 + 5.0 * n * n) * (0.62 - v.y * 0.7) + g * 1.2;
			v.z = v.z * (1.0 - 0.5 * f) + 0.35 * f;
		}
	}
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	wpos = op + bk_org;
	bk_light.a = 0.0;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}

// what a metal or an enamel mirrors
vec3 stuff(vec3 base, vec3 n, float metal) {
	vec3 r = vec3(2.0 * n.z * n.xy, 2.0 * n.z * n.z - 1.0);
	float lam = clamp(dot(n, normalize(vec3(-0.40, 0.66, 0.62))), 0.0, 1.0);
	float lamp = smoothstep(0.20, 0.03, abs(r.y - 0.55 + 0.25 * r.x)) * smoothstep(0.9, 0.5, abs(r.x));
	float dark = smoothstep(0.10, 0.45, r.y + 0.5) ;
	vec3 en = base * (0.30 + 0.85 * lam) + vec3(1.0, 0.97, 0.88) * lamp * 0.55;
	vec3 me = base * (0.16 + 0.70 * dark * (0.55 + 0.45 * smoothstep(-0.2, 0.7, r.y)) + 0.30 * smoothstep(-0.55, -0.85, r.y)) + (base * 0.8 + 0.25) * lamp * 1.1;
	return mix(en, me, metal);
}
vec3 goo_in(vec2 w, float lvl, float d) {
	float t = clock * 0.8 + heat_t * 0.5;
	float n = vnoise(vec2(w.x * 3.0 - t * 2.0, w.y * 5.0)) * 0.6 + vnoise(vec2(w.x * 7.0 + t, w.y * 8.0 - t * 2.0)) * 0.4;
	return GOO * (0.35 + 0.75 * n + 0.16 * heat * (0.6 + 0.4 * beat) + lvl) + vec3(0.6, 0.7, 0.1) * smoothstep(0.66, 0.78, n) * 0.8;
}
void fragment() {
	vec3 col = inst.rgb;
	float px = fwidth(op.x) + fwidth(op.y);
	vec3 c;
	float glow = 0.0;
	if (sheet < 0.5) {                                                  // the plate: dark, its colour, a rim and screws
		vec3 q = block_in(op);
		float rim = max(abs(q.x), abs(q.y));
		c = col * 0.20 + vec3(0.016, 0.018, 0.020);
		c *= 0.80 + 0.35 * vnoise(wpos.xy * vec2(3.0, 24.0));
		float e = smoothstep(0.440, 0.455, rim);
		c = mix(c, col * 0.46, e);
		c *= 1.0 - 0.55 * smoothstep(0.030, 0.0, abs(rim - 0.432));
		if (on.z < 0.5) c = col * (on.y > 0.5 ? 0.55 : 0.18);
		vec2 s = abs(op.xy) - 0.385;
		float sc = length(s) - 0.040;
		if (!bk_has(bk.y, op.x > 0.0 ? 8 : 4) && !bk_has(bk.y, op.y > 0.0 ? 1 : 2) && on.z > 0.5) c = mix(c, vec3(0.42, 0.40, 0.34) * (0.6 + 0.5 * step(s.x, s.y)), smoothstep(px, 0.0, sc));
		vec2 dir; float eb;
		float d = run(op.xy, arms.x, dir, eb);
		c *= 0.45 + 0.55 * smoothstep(0.34, 0.52, d + 0.10 * dir.y);      // the pipe's shadow on it
		if (dying > 0.5 && fall > 0.95) discard;
	} else {
		vec2 dir; float eb;
		float d = run(op.xy, arms.x, dir, eb);
		float R = size(bk_kind, eb, 0.0);
		float k = bk2.y - burst(midx + op.x);
		float hit = dying > 0.5 ? smoothstep(-0.03, 0.05, k) : 0.0;
		if (dying > 0.5) R += 0.10 * hit;
		vec3 n = vec3(dir * d / R, sqrt(max(1.0 - d * d / (R * R), 0.0)));
		float z = sqrt(max(R * R - d * d, 0.0));
		bool main_ = d < R;
		vec3 steel = vec3(0.36, 0.38, 0.40);
		c = vec3(0.0);
		float metal = (bk_kind == 6 || bk_kind == 2) ? 1.0 : (bk_kind == 5 ? 0.55 : 0.0);
		if (main_) {
			vec3 b = col;
			if (bk_kind == 4) b = mix(b, vec3(0.92, 0.88, 0.78), smoothstep(0.055 + px * 0.5, 0.055 - px * 0.5, abs(eb - 0.27)));                // Z: a white band
			if (bk_kind == 3) { n = normalize(n + vec3(0.0, 0.0, 0.0)); b *= 0.72 + 0.40 * smoothstep(-0.6, 0.8, sin(eb * 52.0)); }     // S: ribbed
			if (bk_kind == 6) b = mix(b, vec3(0.05, 0.40, 0.29), smoothstep(0.58, 0.72, vnoise(wpos.xy * 2.3) + 0.25 * vnoise(wpos.xy * 11.0) - 0.05 + 0.15 * smoothstep(0.12, 0.05, eb)) * 0.80);   // L: copper, gone green here and there
			if (eb < 0.078) b = mix(b, col * 0.8 + 0.08, 0.6);
			c = stuff(b, n, metal);
			c *= 1.0 - 0.60 * smoothstep(0.018 + px, 0.0, abs(eb - 0.082));                                                       // under its collar
			if (eb < 0.075) {                                                                                              // bolts round the collar
				float a = asin(clamp(d / R, 0.0, 1.0)) * sign(dot(dir, vec2(0.7, 0.71)));
				float bt = abs(fract(a * 1.6 + 0.5) - 0.5) / 1.6 * R;
				c = mix(c, vec3(0.75, 0.70, 0.58) * (0.5 + 0.6 * n.z), smoothstep(0.030, 0.018, length(vec2(bt, eb - 0.036))) * 0.8);
			}
			if (bk_kind == 5) {                                                                                       // J: rivets in rows
				float a = asin(clamp(d / R, 0.0, 1.0)) * sign(dot(dir, vec2(0.7, 0.71)));
				vec2 g = vec2(abs(abs(a) - 0.75) * R, abs(fract(eb * 7.0) - 0.5) / 7.0);
				c = mix(c, col * 1.25 + 0.15, smoothstep(0.026, 0.016, length(g)) * step(0.09, eb));
			}
			if (bk_kind == 0) c = mix(c, stuff(vec3(0.60, 0.60, 0.58), n, 1.0), smoothstep(0.045, 0.040, abs(eb - 0.30)) * 0.9);      // I: steel clamps
			// the glass
			bool eye = (bk_kind == 0 || bk_kind == 3 || bk_kind == 4 || bk_kind == 5 || bk_kind == 6) && (plc.x == 1 || plc.x == 2) && bk_who < 3;
			if (eye) {
				float w = max(d - 0.165, 0.175 - min(eb, 0.5) + 0.0);
				float g = smoothstep(px * 0.5, -px * 0.5, w);
				float fr = smoothstep(0.040 + px * 0.5, 0.040 - px * 0.5, w);
				c = mix(c, stuff(vec3(0.70, 0.52, 0.24), normalize(n + vec3(dir * 0.6, 0.0) * smoothstep(-0.01, 0.04, w)), 1.0), fr);
				float lvl = -0.06 + 0.05 * heat + 0.030 * sin(wpos.x * 7.0 + clock * 2.3) + 0.02 * beat * heat;
				vec3 inn = mix(vec3(0.010, 0.030, 0.016), goo_in(wpos.xy, 0.1, d), smoothstep(px, -px, op.y - lvl));
				inn += vec3(0.5, 1.0, 0.3) * smoothstep(0.03, 0.0, abs(op.y - lvl)) * 0.5;
				inn += vec3(0.85, 1.0, 0.9) * smoothstep(0.03, 0.01, abs(d - 0.09)) * step(0.0, dir.y - dir.x) * 0.35;
				c = mix(c, inn, g);
				glow = g * 0.5;
			}
		}
		// couplings
		if (arms.y != 0) {
			vec2 d2; float fl;
			float b = couple(op.xy, arms.y, d2, fl), r2 = 0.165 + 0.085 * fl;
			float z2 = sqrt(max(r2 * r2 - b * b, 0.0));
			if (b < r2 && (!main_ || z2 > z)) {
				vec3 n2 = vec3(d2 * b / r2, z2 / r2);
				if (fl > 0.5) { float s = floor(n2.x * 2.0 + n2.y * 2.0 + 0.5) / 2.0; n2 = normalize(vec3(abs(d2) * s, 0.8)); }      // a hexagon nut
				c = stuff(steel, n2, 1.0) * (0.75 + 0.25 * fl);
				main_ = true;
			}
		}
		if (!main_) discard;
		// O: the four bends go round a gauge
		if (bk_kind == 1 && bk_who < 3) {
			vec2 s = sign(op.xy);
			if (bk_has(bk.y, s.x > 0.0 ? 8 : 4) && bk_has(bk.y, s.y > 0.0 ? 1 : 2) && bk_has(bk2.x, (s.y > 0.0 ? 1 : 4) * (s.x > 0.0 ? 2 : 1))) {
				vec2 q = op.xy - s * 0.5;
				float r = length(q);
				if (r < 0.40) {
					vec3 dial = vec3(0.88, 0.84, 0.72) * (0.85 + 0.3 * q.y);
					float an = atan(q.x, q.y);
					float tick = smoothstep(0.10, 0.05, abs(fract(an * 2.546 + 0.5) - 0.5)) * smoothstep(0.015, 0.0, abs(r - 0.27) - 0.025) * step(abs(an), 2.4);
					dial = mix(dial, vec3(0.85, 0.08, 0.04), smoothstep(0.02, 0.0, abs(r - 0.30) - 0.015) * step(1.0, an) * step(an, 2.4));
					dial = mix(dial, vec3(0.04), tick);
					float na = -2.2 + 1.35 * heat + 0.07 * sin(clock * 21.0) * heat + 0.12 * beat;
					vec2 nd = vec2(sin(na), cos(na));
					float t = dot(q, nd);
					dial = mix(dial, vec3(0.10, 0.02, 0.02), smoothstep(px, 0.0, max(abs(dot(q, vec2(nd.y, -nd.x))) - 0.018, max(t - 0.25, -t - 0.07))));
					dial = mix(dial, vec3(0.5, 0.36, 0.14), smoothstep(px, 0.0, r - 0.04));
					dial += vec3(0.9) * smoothstep(0.03, 0.0, abs(length(q - vec2(0.05, -0.06)) - 0.26)) * step(0.0, q.y - q.x) * 0.35;
					vec3 rn = normalize(vec3(q / max(r, 0.01) * (r - 0.36) * 22.0, 0.8));
					c = mix(stuff(vec3(0.72, 0.52, 0.22), rn, 1.0), dial, smoothstep(px * 0.5, -px * 0.5, r - 0.325));
				} else c *= 0.55 + 0.45 * smoothstep(0.40, 0.50, r);
			}
		}
		// T: a valve wheel on its tee
		int na_ = (arms.x & 1) + ((arms.x >> 1) & 1) + ((arms.x >> 2) & 1) + ((arms.x >> 3) & 1);
		if (bk_kind == 2 && na_ == 3) {
			float a = clock * 0.5 + heat_t * 0.9;
			vec2 q = vec2(op.x * cos(a) - op.y * sin(a), op.x * sin(a) + op.y * cos(a));
			float r = length(q);
			float an = atan(q.y, q.x);
			float sp = abs(fract(an / 1.2566 + 0.5) - 0.5) * 1.2566 * r;
			float w = min(abs(r - 0.30) - 0.050, min(max(sp - 0.032, r - 0.3), r - 0.085));
			c *= 0.50 + 0.50 * smoothstep(0.0, 0.10, w);
			vec3 wn = normalize(vec3(op.xy / max(r, 0.01) * clamp((r - 0.30) * 18.0, -1.0, 1.0), 0.7));
			c = mix(c, stuff(vec3(0.80, 0.07, 0.04), wn, 0.0), smoothstep(px * 0.5, -px * 0.5, w));
			c = mix(c, vec3(0.75, 0.70, 0.55), smoothstep(px * 0.5, -px * 0.5, r - 0.04));
		}
		if (dying > 0.5) {                                                    // glass, goo, nothing
			float wx = midx + op.x;
			vec3 g = goo_in(vec2(wx * 0.6 - bk2.y * 9.0 * sign(midx + 0.01), wpos.y * 0.6), 0.10, d);
			g = g * (0.45 + 0.75 * n.z) + vec3(0.9, 1.0, 0.7) * smoothstep(0.90, 0.96, dot(n, normalize(vec3(-0.4, 0.6, 0.6)))) * 0.9;
			g += vec3(0.8, 1.0, 0.5) * exp(-abs(k - 0.02) * 26.0) * 1.2;
			c = mix(c, g, hit);
			if (fall > 0.0) {
				float thin = vnoise(vec2((midx + op.x) * 4.0, op.y * 1.5 + 3.0)) * 0.6 + 0.4 * n.z;
				if (thin < fall * 1.05 - 0.22) discard;
			}
			glow = hit;
		}
	}
	c += col * (0.03 * heat * beat + 0.08 * piece);
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) {                                                           // red hot
		float f = fbm(wpos.xy * 2.0 + vec2(0.0, -clock * 2.0));
		c = mix(c, mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.70, 0.22), f) * (0.5 + 1.1 * f) * (1.0 + 0.25 * sin(clock * 14.0)), ar * 0.75);
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = c * (1.0 - glow), emi = c * glow;
	block_end(alb, emi, vec3(op.xy, 0.5), vec3(0.0, 0.0, 1.0));
	ALBEDO = alb + emi;
}
