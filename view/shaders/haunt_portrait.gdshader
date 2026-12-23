shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "haunt.gdshaderinc"
global uniform vec4 piece_at;
varying flat vec4 inst;           // r who it is (quarters), g a seed
varying vec2 p;                   // -1..1 across, -1.24..1.24 up
varying vec3 wp;
varying flat vec2 to;
// The family. Their eyes go with the piece, all of them, all the time; they hang a little crooked, and when it blows they swing on their
// nails and scream.
void vertex() {
	inst = INSTANCE_CUSTOM;
	p = VERTEX.xy * vec2(2.0, 2.48);
	vec3 mid = MODEL_MATRIX[3].xyz;
	vec2 d = piece_at.xy - mid.xy;
	to = d / max(length(d), 5.0);
	float a = 0.022 * sin(inst.g * 37.0) + 0.22 * sin(boom_ * 6.5 + inst.g * 5.0) * exp(-boom_ * 1.1) * step(0.02, boom_) + 0.05 * drive_ * sin(clock * 2.1 + inst.g * 20.0);
	vec2 sz = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)), v = (VERTEX.xy - vec2(0.0, 0.5)) * sz;
	v = vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
	VERTEX.xy = v / sz + vec2(0.0, 0.5);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float ell(vec2 q, vec2 r) { return (length(q / r) - 1.0) * min(r.x, r.y); }
#define in_(d) clamp(0.5 - (d) / px, 0.0, 1.0)
float soft(float d, float w) { return smoothstep(w, -w, d); }
void fragment() {
	float px = (fwidth(p.x) + fwidth(p.y)) * 0.8;
	float e = min(1.0 - abs(p.x), 1.24 - abs(p.y));
	int who = int(inst.r * 4.0);
	vec3 l = hm_light(wp, vec3(0.0, 0.0, 1.0)), c;
	const float F = 0.21;
	if (e < F) {                                             // gilt, carved: leaves run round it
		bool up = 1.0 - abs(p.x) < 1.24 - abs(p.y);
		float al = up ? p.y : p.x;
		vec2 out_ = up ? vec2(sign(p.x), 0.0) : vec2(0.0, sign(p.y));
		float u = e / F, h = sin(u * 9.0) * 0.7;
		float lf = sin(al * 26.0 + (u - 0.5) * 8.0 * sign(sin(al * 13.0))) * smoothstep(0.15, 0.4, u) * smoothstep(0.85, 0.6, u);
		vec3 n = normalize(vec3(out_ * (h + 0.4) + (up ? vec2(0.0, lf) : vec2(lf, 0.0)) * 0.9, 1.0));
		vec2 co = vec2(1.0, 1.24) - abs(p);                         // a rose at each corner
		float r = length(co - 0.14);
		if (r < 0.17) { vec2 g = (co - 0.14) * -sign(p); float a = atan(g.y, g.x); n = normalize(vec3(g / 0.17 * 0.9 + 0.4 * vec2(cos(a), sin(a)) * cos(a * 5.0) * step(0.05, r), 0.8)); }
		vec3 li = hm_light(wp, n);
		c = vec3(0.68, 0.40, 0.11) * li * 2.1 + vec3(1.0, 0.80, 0.42) * pow(max(dot(n, normalize(vec3(-sign(wp.x) * 0.3, -0.25, 1.0))), 0.0), 9.0) * li * 0.9;
		c *= 0.55 + 0.6 * smoothstep(0.0, 0.10, u) * smoothstep(1.0, 0.86, u);
		c *= 0.80 + 0.3 * vnoise(p * 9.0);
	} else {
		float sc = smoothstep(0.10, 0.30, boom_) * smoothstep(3.0, 2.0, boom_);                    // they scream
		vec2 q = p + (vec2(vnoise(p * 2.5 + clock * 1.3), vnoise(p.yx * 2.5 - clock * 1.1)) - 0.5) * (0.10 * sc + 0.02 * drive_);
		q.y += 0.02 * sin(clock * 0.8 + inst.g * 20.0);                                                // they breathe
		vec3 bg = who == 0 ? vec3(0.10, 0.045, 0.035) : who == 1 ? vec3(0.055, 0.080, 0.045) : who == 2 ? vec3(0.10, 0.075, 0.030) : vec3(0.035, 0.060, 0.090);
		c = bg * (1.7 - 1.1 * length(q * vec2(0.9, 0.7))) * (0.7 + 0.6 * vnoise(q * 3.0 + inst.g * 20.0));
		vec2 f = q - vec2(0.0, 0.20);                              // from the middle of its face
		f.y /= 1.0 + 0.30 * sc * smoothstep(0.1, -0.4, f.y);
		vec3 skin = who == 0 ? vec3(0.70, 0.55, 0.44) : who == 1 ? vec3(0.60, 0.44, 0.33) : who == 2 ? vec3(0.30, 0.27, 0.25) : vec3(0.74, 0.69, 0.54);
		vec3 dress = who == 0 ? vec3(0.26, 0.020, 0.050) : who == 1 ? vec3(0.030, 0.045, 0.090) : who == 2 ? vec3(0.23, 0.10, 0.03) : vec3(0.035, 0.085, 0.13);
		float shd = max(ell(q - vec2(0.0, -1.30), vec2(0.80, 0.86)), -1.2 - q.y);                      // shoulders
		float fd = 0.5 + 0.5 * sin(q.x * 17.0 + 4.0 * vnoise(q * vec2(2.0, 1.0)));
		float lft = 0.55 + 0.45 * smoothstep(0.5, -0.5, q.x * sign(wp.x) * -1.0);                     // lit from the candles' side
		vec2 ex = vec2(0.125, 0.045), er = vec2(0.075, 0.046);
		if (who == 0) {
			c = mix(c, vec3(0.030, 0.020, 0.028) * (0.8 + 1.2 * step(0.55, fract(f.y * 6.0 + 0.5 * sin(f.x * 9.0)))), in_(ell(f - vec2(0.0, 0.38), vec2(0.34, 0.50))));     // her hair, piled up
			c = mix(c, vec3(0.62, 0.62, 0.60), in_(abs(f.x - 0.13 + 0.10 * sin(f.y * 7.0)) - 0.030) * in_(ell(f - vec2(0.0, 0.38), vec2(0.33, 0.49))));
			float a = atan(f.x, -f.y - 0.10), ra = length(f + vec2(0.0, 0.10));
			c = mix(c, vec3(0.55, 0.53, 0.46) * (0.55 + 0.45 * abs(sin(a * 14.0))), in_(ra - 0.52 - 0.03 * abs(sin(a * 14.0))) * step(f.y, -0.02) * in_(0.10 - ra));      // a collar of lace
			c = mix(c, dress * (0.5 + 1.0 * fd) * lft, in_(shd));
			c = mix(c, skin * 0.70, in_(max(abs(f.x) - 0.085, abs(f.y + 0.38) - 0.16)));
			c = mix(c, skin * lft, in_(ell(f, vec2(0.245, 0.315) - vec2(0.05 * smoothstep(0.0, -0.3, f.y), 0.0))));
			c = mix(c, vec3(0.05, 0.85, 0.40) * (0.5 + 0.8 * danger_ + 0.4 * sin(clock * 1.4)), in_(ell(f - vec2(0.0, -0.56), vec2(0.055, 0.070))));
			c = mix(c, vec3(0.50, 0.30, 0.08), in_(abs(ell(f - vec2(0.0, -0.56), vec2(0.055, 0.070)) - 0.015) - 0.012));
		} else if (who == 1) {
			c = mix(c, dress * (0.6 + 0.7 * fd) * lft, in_(shd));
			c = mix(c, vec3(0.62, 0.60, 0.55), in_(max(abs(f.x) * 1.0 + (f.y + 0.40) * 0.35 - 0.12, max(-f.y - 0.95, f.y + 0.30))));                    // shirt
			vec2 b = vec2(abs(f.x), f.y + 0.40);
			c = mix(c, vec3(0.42, 0.02, 0.03), in_(max(b.x - 0.17, abs(b.y) - 0.025 - b.x * 0.35)));
			c = mix(c, skin * lft, in_(ell(f, vec2(0.265, 0.320))));
			vec3 ha = vec3(0.34, 0.30, 0.27) * (0.7 + 0.6 * vnoise(f * vec2(30.0, 14.0)));
			c = mix(c, ha, in_(ell(vec2(abs(f.x) - 0.255, f.y + 0.08), vec2(0.095, 0.26 + 0.03 * sin(f.y * 40.0)))));                                    // whiskers down to there
			c = mix(c, ha * 0.9, in_(ell(vec2(abs(f.x) - 0.10, f.y + 0.125 + 0.9 * abs(f.x) * abs(f.x)), vec2(0.135, 0.050))) * (1.0 - sc));
			vec3 hat = vec3(0.022, 0.020, 0.026) * (1.0 + 1.6 * soft(abs(f.x + 0.12) - 0.05, 0.07));
			c = mix(c, hat, in_(max(abs(f.x) - 0.255 - 0.05 * smoothstep(0.3, 0.8, f.y), abs(f.y - 0.52) - 0.30)));
			c = mix(c, vec3(0.30, 0.02, 0.03), in_(max(abs(f.x) - 0.26, abs(f.y - 0.29) - 0.045)));
			c = mix(c, hat, in_(ell(f - vec2(0.0, 0.225), vec2(0.43, 0.055))));
		} else if (who == 2) {                                    // the cat, who owned the house
			c = mix(c, dress * (0.6 + 0.8 * fd) * lft, in_(shd));
			vec2 er2 = vec2(abs(f.x) - 0.20, f.y - 0.30);
			float ear = max(er2.y - 0.24 + abs(er2.x - 0.03) * 2.3, -er2.y - 0.12);
			c = mix(c, skin * 0.8 * lft, in_(ear));
			c = mix(c, vec3(0.45, 0.20, 0.18), in_(ear + 0.07));
			float ra = length((f + vec2(0.0, 0.34)) * vec2(1.0, 1.7)), a = atan(f.x, f.y + 0.34);
			c = mix(c, vec3(0.70, 0.69, 0.63) * (0.45 + 0.55 * abs(sin(a * 13.0))) * lft, in_(ra - 0.60 - 0.02 * sin(a * 26.0)));                                         // its ruff
			c = mix(c, skin * lft * (0.75 + 0.45 * step(0.5, fract(f.x * 4.0 * sign(f.x) + f.y * 1.5)) * smoothstep(0.02, 0.2, f.y)), in_(ell(f, vec2(0.325, 0.290))));
			c = mix(c, vec3(0.62, 0.58, 0.52) * lft, in_(ell(vec2(abs(f.x) - 0.065, f.y + 0.125), vec2(0.095, 0.075))));
			c = mix(c, vec3(0.55, 0.20, 0.20), in_(max(abs(f.x) + (0.0 - f.y - 0.045) * -0.9 - 0.05, abs(f.y + 0.062) - 0.024)));
			for (int i = 0; i < 3; i++) c = mix(c, vec3(0.75), in_(abs(f.y + 0.10 + (float(i) - 1.0) * (abs(f.x) - 0.05) * 0.28 - 0.0) - 0.004) * step(0.13, abs(f.x)) * step(abs(f.x), 0.46) * 0.7);
			ex = vec2(0.140, 0.060); er = vec2(0.078, 0.066);
		} else {                                                  // the admiral
			c = mix(c, dress * (0.6 + 0.7 * fd) * lft, in_(shd));
			vec2 ep = vec2(abs(f.x) - 0.58, f.y + 0.70);
			c = mix(c, vec3(0.62, 0.38, 0.08) * (0.6 + 0.7 * step(0.5, fract(ep.x * 16.0)) * step(ep.y, 0.0) + 0.3 * step(0.0, ep.y)), in_(max(ell(ep, vec2(0.21, 0.13)), 0.0)));
			c = mix(c, vec3(0.60, 0.36, 0.08), in_(length(vec2(abs(f.x) - 0.09, fract((f.y + 0.62) * 5.0) / 5.0 - 0.1)) - 0.028) * step(f.y, -0.52));
			c = mix(c, vec3(0.62, 0.58, 0.46), in_(max(abs(f.x) - 0.14, abs(f.y + 0.42) - 0.10)) * (0.5 + 0.5 * step(0.4, fract(f.y * 14.0))));
			float jaw = 0.05 * (0.5 + 0.5 * sin(clock * 2.0)) * drive_ + 0.10 * sc;
			c = mix(c, skin * 0.85 * lft, in_(max(ell(f - vec2(0.0, -0.20 - jaw), vec2(0.150, 0.110)), 0.0)));
			c = mix(c, skin * lft, in_(ell(f - vec2(0.0, 0.05), vec2(0.265, 0.250))));
			c = mix(c, vec3(0.03, 0.02, 0.02), in_(max(abs(f.x) + (f.y + 0.04) * 0.6 - 0.032, abs(f.y + 0.075) - 0.045)));
			float te = max(abs(f.x) - 0.125, abs(f.y + 0.200 + jaw * 0.5) - 0.045 - jaw * 0.4);
			c = mix(c, vec3(0.06, 0.04, 0.03), in_(te) * max(step(0.40, abs(fract(f.x * 15.0) - 0.5)), step(abs(f.y + 0.200 + jaw * 0.5), 0.006 + jaw * 0.45)));
			c = mix(c, vec3(0.03, 0.02, 0.02), in_(ell(vec2(abs(f.x) - 0.115, f.y - 0.045), vec2(0.092, 0.085))));
			float hat = max(ell(f - vec2(0.0, 0.16), vec2(0.62, 0.36)), 0.175 + 0.30 * f.x * f.x - f.y);
			c = mix(c, vec3(0.020, 0.024, 0.040), in_(hat));
			c = mix(c, vec3(0.62, 0.38, 0.08), in_(abs(hat + 0.035) - 0.014) * step(0.25, f.y - 0.1));
			c = mix(c, vec3(0.60, 0.05, 0.05), in_(length(f - vec2(0.20, 0.38)) - 0.060));
			ex = vec2(0.115, 0.045); er = vec2(0.045, 0.045);
		}
		// and the eyes
		float shut = step(fract(clock * 0.13 + inst.g * 3.7), 0.02);
		for (int i = 0; i < 2; i++) {
			vec2 q2 = f - vec2(i == 0 ? -ex.x : ex.x, ex.y);
			vec2 r2 = er * vec2(1.0, (1.0 + 0.55 * sc) * (1.0 - 0.9 * shut));
			vec2 g = q2 - to * er * vec2(0.55, 0.50);
			if (who == 3) {                                         // only a light in his
				c += (hm_fire() + 0.2) * (smoothstep(0.030, 0.012, length(g)) * 1.3 + 0.30 * exp(-length(g) * 26.0)) * (1.0 - shut);
				continue;
			}
			float d = ell(q2, r2);
			c = mix(c, skin * 0.35, in_(d - 0.018));
			c = mix(c, who == 2 ? vec3(0.90, 0.72, 0.10) : vec3(0.86, 0.84, 0.74), in_(d));
			float ir = length(g * vec2(who == 2 ? 2.6 : 1.0, 1.0));
			c = mix(c, who == 2 ? vec3(0.01) : mix(vec3(0.10, 0.22, 0.18), vec3(0.9, 0.10, 0.04), danger_), in_(ir - 0.034 + (who == 2 ? -0.02 : 0.0)) * in_(d));
			c = mix(c, vec3(0.005), in_(ir - 0.018) * in_(d));
			c += vec3(0.8) * in_(length(g - vec2(-0.012, 0.014)) - 0.009) * in_(d);
			if (who < 2) c = mix(c, skin * 0.30, in_(abs(q2.y - 0.082 - (who == 0 ? 0.03 : 0.0) - 0.05 * sc + 2.0 * q2.x * q2.x) - (who == 0 ? 0.008 : 0.018)) * step(abs(q2.x), 0.095));                 // brows
		}
		if (who < 2) {
			c = mix(c, skin * 0.45, in_(abs(f.x - 0.012 * sin(f.y * 30.0) - 0.02) - 0.008) * step(-0.085, f.y) * step(f.y, 0.02) * 0.7);
			float mo = ell(f - vec2(0.0, -0.175 - 0.02 * sc), vec2(0.070 + 0.02 * sc, 0.012 + 0.105 * sc));
			c = mix(c, mix(who == 0 ? vec3(0.45, 0.03, 0.05) : skin * 0.4, vec3(0.02, 0.0, 0.0), sc), in_(mo));
		} else if (who == 2) c = mix(c, vec3(0.03, 0.0, 0.0), in_(ell(f - vec2(0.0, -0.15), vec2(0.085, 0.11 * sc + 0.001))) * sc);
		// old paint, under old varnish
		vec2 k = p * 7.0;
		float cr = abs(vnoise(k + 3.0) - vnoise(k * 1.3 + 9.0));
		c *= 1.0 - 0.32 * smoothstep(0.035, 0.0, cr);
		c *= 0.86 + 0.28 * vnoise(vec2(p.x * 26.0 + p.y * 9.0, p.y * 34.0 - p.x * 8.0));
		c = mix(c, c * vec3(1.15, 0.95, 0.60), 0.45);
		c *= (l * 1.55 + 0.26) * (0.45 + 0.55 * smoothstep(F, F + 0.16, e));
		c += l * 0.05 * smoothstep(0.5, 0.0, abs(p.x * 0.8 + p.y - 0.7));
	}
	ALBEDO = shown(max(c, 0.0));
}
