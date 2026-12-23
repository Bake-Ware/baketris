shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// A pharmacist's jar on a quad. custom: what is in it (0 capsules, 0.3 balls, 0.6 a fizzing mixture, 0.9 germs in their broth), a seed, how full, its colour
uniform bool front = false;        // only what the glass mirrors, over what swims in it
uniform float boom_t = 99.0;
uniform float drive = 0.0;
varying flat vec4 cu;
varying flat float asp;
void vertex() {
	cu = INSTANCE_CUSTOM;
	asp = length(MODEL_MATRIX[1].xyz) / length(MODEL_MATRIX[0].xyz);
	float hop = boom_t < 2.0 ? abs(sin(boom_t * 8.0 + cu.y * 3.0)) * exp(-boom_t * 2.6) : 0.0;
	VERTEX.y += hop * 0.16;
	VERTEX.x += VERTEX.y * hop * 0.12 * sin(cu.y * 40.0);
}
float box(vec2 p, vec2 b, float r) { vec2 d = abs(p) - b + r; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r; }
vec3 hue(float h) {
	return h < 0.2 ? vec3(0.95, 0.10, 0.22) : (h < 0.4 ? vec3(1.0, 0.55, 0.04) : (h < 0.6 ? vec3(0.06, 0.62, 0.42) : (h < 0.8 ? vec3(0.10, 0.32, 0.90) : vec3(0.50, 0.16, 0.85))));
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0 * asp);       // -1..1 across, y up
	float H = asp, px = fwidth(p.x) * 1.2;
	vec2 bm = vec2(0.0, -0.13 * H);
	float body = box(p - bm, vec2(0.90, 0.80 * H), 0.26);
	float neck = box(p - vec2(0.0, 0.68 * H), vec2(0.62, 0.12 * H), 0.05);
	float glass = min(body, neck);
	float lid = min(box(p - vec2(0.0, 0.80 * H), vec2(0.70, 0.075 * H), 0.05), length((p - vec2(0.0, 0.93 * H)) * vec2(1.0, 1.15)) - 0.13);
	float x = clamp(p.x / 0.90, -1.0, 1.0);
	float round_ = sqrt(max(1.0 - x * x, 0.0));
	vec3 c = vec3(0.0);
	float a = 0.0;
	float d = body;
	if (!front) {
		a = smoothstep(px, -px, glass) * 0.40;
		c = vec3(0.02, 0.10, 0.10);
		float in_ = smoothstep(px, -px, body + 0.085);
		float kind = cu.x, lvl = bm.y + (-0.80 + 1.60 * cu.z) * H;
		vec3 h1 = hue(cu.w), h2 = hue(fract(cu.w + 0.37));
		vec2 q = vec2(asin(x) * 0.85, p.y);
		if (kind < 0.5) {                                // capsules or balls, heaped, two deep
			vec3 cc = vec3(0.015, 0.03, 0.03);
			float got = 0.0;
			for (int k = 0; k < 2; k++) {
				float s = kind < 0.2 ? 0.40 : 0.30;
				vec2 g = q / s + float(k) * 3.43 + cu.y * 19.0;
				vec2 gi = floor(g);
				float h = ihash(gi + float(k) * 57.0);
				vec2 f = g - gi - 0.5 - (vec2(h, fract(h * 13.0)) - 0.5) * 0.25;
				float top = lvl + 0.10 * sin(q.x * 3.0 + cu.y * 9.0) - 0.16;
				if ((gi.y + 0.5 - float(k) * 3.43 - cu.y * 19.0) * s > top) continue;
				float an = h * 6.28;
				vec2 r = vec2(f.x * cos(an) + f.y * sin(an), f.y * cos(an) - f.x * sin(an));
				float len = kind < 0.2 ? 0.24 : 0.0, rad = kind < 0.2 ? 0.25 : 0.47;
				vec2 e = vec2(r.x - clamp(r.x, -len, len), r.y);
				float dd = length(e) - rad;
				if (dd < 0.03) {
					vec3 m = kind < 0.2 ? (r.x > 0.0 ? h1 : mix(h1, vec3(0.95, 0.92, 0.84), 0.86)) : (h > 0.66 ? h1 : (h > 0.33 ? h2 : vec3(0.95, 0.90, 0.82)));
					float up = dot(e / rad, vec2(0.2, 0.9));
					vec3 m2 = m * (0.42 + 0.45 * up + 0.25 * float(k)) + vec3(0.55) * smoothstep(0.32, 0.20, length(e / rad - vec2(-0.25, 0.45)));
					cc = mix(cc, m2, smoothstep(0.03, -0.01, dd));
					got = 1.0;
				}
			}
			float under = smoothstep(lvl + 0.12, lvl - 0.2, p.y);
			c = mix(c, cc, in_ * max(got, under));
			a = max(a, in_ * max(got, under));
		} else {
			vec3 li = kind < 0.75 ? h1 : vec3(0.32, 0.62, 0.12);
			float up = drive * 0.35 * step(kind, 0.75);
			lvl += (0.05 * heat + up) * H * step(kind, 0.75) + 0.02 * sin(q.x * 4.0 + clock * 2.0);
			lvl = min(lvl, bm.y + 0.80 * H - 0.09);
			float wet = smoothstep(px, -px, p.y - lvl) * in_;
			vec3 lc = li * (0.16 + 0.30 * smoothstep(-H, H, p.y) + 0.35 * pow(abs(x), 3.0) * step(0.0, x));
			for (int k = 0; k < 2; k++) {
				float s = 0.16 + 0.12 * float(k);
				vec2 g = q / s + vec2(cu.y * 40.0, -(clock * (0.5 + 0.2 * float(k)) + heat_t * 0.35) / s * 0.5);
				vec2 gi = floor(g);
				float h = ihash(gi);
				float dd = length(g - gi - 0.5 - 0.2 * vec2(sin(clock * 2.0 + h * 40.0), 0.0));
				lc += (li * 0.5 + 0.35) * smoothstep(0.08, 0.02, abs(dd - 0.10 - 0.18 * h)) * step(h, 0.30 + 0.18 * heat) * 0.7;
			}
			lc += (li * 0.4 + 0.5) * smoothstep(0.10, 0.0, lvl - p.y) * (0.5 + 0.5 * vnoise(vec2(q.x * 14.0, clock * 2.0)));
			c = mix(c, lc, wet);
			a = max(a, wet * (kind < 0.75 ? 0.90 : 0.82));
		}
		c *= 0.45 + 0.60 * round_;
	}
	// the glass itself
	float rim = smoothstep(0.085, 0.0, -glass) * smoothstep(px, -px, glass);
	float hl = smoothstep(0.045, 0.02, abs(x + 0.66)) * smoothstep(0.62 * H, 0.52 * H, abs(p.y - bm.y)) * 0.75 + smoothstep(0.03, 0.01, abs(x - 0.76)) * smoothstep(0.5 * H, 0.4 * H, abs(p.y - bm.y)) * 0.30;
	hl *= smoothstep(px, -px, body + 0.05);
	vec3 gl = vec3(0.55, 0.95, 0.88) * rim * 0.42 + vec3(0.92, 1.0, 0.98) * hl;
	if (front) { c = gl; a = clamp(rim * 0.4 + hl * 0.8, 0.0, 1.0); if (a > 0.0) c /= max(a, 0.2); }
	else { c += gl * 0.8; a = max(a, rim * 0.5 + hl * 0.8); }
	// its lid: turned wood or brass
	float l = smoothstep(px, -px, lid);
	vec3 wd = (cu.y > 0.5 ? vec3(0.34, 0.15, 0.06) : vec3(0.62, 0.42, 0.16)) * (0.35 + 0.9 * sqrt(max(1.0 - pow(p.x / 0.72, 2.0), 0.0))) + vec3(0.25) * smoothstep(0.10, 0.0, abs(p.x + 0.36)) * 0.5;
	wd *= 0.72 + 0.28 * smoothstep(0.02, 0.05, abs(p.y - 0.78 * H));
	c = mix(c, wd, l); a = max(a, l);
	// a paper label with a blot of its colour
	float lb = box(p - vec2(0.0, bm.y - 0.05 * H), vec2(0.42, 0.22), 0.05);
	if (!front && cu.x < 0.75 && asp > 1.1) {
		float k = smoothstep(px, -px, lb);
		vec3 pa = vec3(0.80, 0.74, 0.58) * (0.6 + 0.4 * round_);
		pa = mix(pa, vec3(0.10, 0.30, 0.26), smoothstep(px, 0.0, abs(lb + 0.05) - 0.012));
		pa = mix(pa, vec3(0.12, 0.06, 0.05), step(0.45, vnoise(vec2(p.x * 26.0 + cu.y * 99.0, 2.0))) * smoothstep(px, 0.0, abs(p.y - lb * 0.0 - bm.y + 0.05 * H - 0.05) - 0.022) * step(abs(p.x), 0.28));
		pa = mix(pa, hue(cu.w), smoothstep(px, -px, length(p - vec2(0.0, bm.y - 0.05 * H - 0.09)) - 0.055));
		c = mix(c, pa, k); a = max(a, k);
	}
	ALBEDO = shown(c);
	ALPHA = a;
}
