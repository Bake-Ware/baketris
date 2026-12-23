shader_type spatial;
render_mode cull_back, fog_disabled;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
#include "relief.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a a seed
varying flat vec3 own_;
#define turn own_.x
#define part own_.y      // 0 the mat behind, 1 the mug, 2 its handle, 3 the foam
#define sd own_.z
varying vec4 op_;
#define op op_.xyz
#define gone op_.w
global uniform vec4 gust;     // x a thing has landed (1, going), yz where
// Seven mugs, each on a mat of its colour: 0 cut glass with raspberry in it, 1 glazed stoneware with a heart, 2 the dimpled one, full of gold,
// 3 enamelled tin, 4 one with a face, 5 fluted green glass, 6 staves and copper hoops. Foam on all of them: it slops when something lands,
// and all out it runs over. Cleared, neighbours touch mugs, the foam jumps out, and they are off.
const float CX = -0.055;
const float Y0 = -0.455;
const float HI = 0.79;

float girth(int k, float t) {
	float foot = smoothstep(0.10, 0.06, t), lip = smoothstep(0.90, 0.94, t);
	if (k == 0) return 0.315 + 0.060 * t + 0.02 * foot;
	if (k == 1) return 0.335 + 0.045 * sin(3.1416 * t) + 0.022 * max(foot, lip);
	if (k == 2) return 0.355 + 0.022 * foot;
	if (k == 3) return 0.372 - 0.030 * t + 0.022 * lip;
	if (k == 4) return 0.315 + 0.068 * sin(3.1416 * (t * 0.85 + 0.08));
	if (k == 5) return 0.375 - 0.050 * sin(3.1416 * t) + 0.01 * foot;
	return 0.385 - 0.045 * t;
}
float over_() { return clamp((heat - 1.7) * 1.1, 0.0, 1.0); }
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	part = floor(UV2.x * 20.0 + 0.5);
	vec3 at = MODEL_MATRIX[3].xyz;
	sd = fract(inst.a * 17.0 + (bk_who == 0 ? 0.0 : at.x * 0.37 + at.y * 0.61)) * 6.0;
	vec3 v = VERTEX, n = NORMAL;
	op = v;
	float near = gust.x * exp(-0.10 * dot(at.xy - gust.yz, at.xy - gust.yz));
	if (part > 0.5 && part < 1.5) {
		float t = clamp((v.y - Y0) / HI, 0.0, 1.0), r = girth(bk_kind, t), r2 = girth(bk_kind, t + 0.02);
		vec2 d = (v.xz - vec2(CX, 0.0)) / 0.36;
		v.xz = vec2(CX, 0.0) + d * r;
		if (abs(n.y) < 0.8) n = normalize(vec3(d.x, -(r2 - r) / (0.02 * HI), d.y));
	} else if (part > 2.5) {
		vec3 q = v - vec3(CX, 0.338, 0.0);
		float a = atan(q.x, q.z);
		float l = sin(a * 4.0 + sd * 2.1) * 0.5 + sin(a * 7.0 - sd * 3.0 + q.y * 22.0) * 0.5;
		q *= 1.0 + 0.085 * l + 0.03 * sin(clock * 1.3 + sd + a);
		q.y *= 0.50 + 0.14 * over_() * (0.6 + 0.4 * sin(clock * 5.0 + sd * 4.0)) + near * 0.40 * sin(clock * 31.0 + sd);
		q.x += near * 0.05 * sin(clock * 24.0 + sd * 2.0);
		v = q + vec3(CX, 0.348, 0.0);
	}
	turn = morph_glow(at);
	mat3 m = mat3(1.0);
	gone = 0.0;
	if (dying > 0.5) {
		float k = clamp(bk2.y, 0.0, 1.0), r = bk_h(at.x * 1.31 + at.y * 0.37), r2 = bk_h(at.x * 2.7 + 0.4);
		gone = k;
		float s = mod(floor(at.x), 2.0) > 0.5 ? 1.0 : -1.0;                      // which way its neighbour is
		if (part < 0.5) v *= 1.0 - smoothstep(0.04, 0.24, k);
		else {
			float back_ = smoothstep(0.0, 0.11, k) * smoothstep(0.23, 0.12, k), hit = smoothstep(0.12, 0.225, k), t = max(k - 0.235, 0.0);
			float ang = s * (0.42 * back_ - 0.40 * hit * smoothstep(0.42, 0.22, k)) + s * t * (7.0 + 9.0 * r);
			m = bk_rot(vec3(0.0, 0.0, 1.0), ang) * bk_rot(vec3(1.0, 0.0, 0.0), t * (r2 - 0.5) * 16.0);
			if (part > 2.5) {                                                // the foam does not come along
				float j = smoothstep(0.0, 0.03, t);
				v = (v - vec3(CX, 0.33, 0.0)) * (1.0 + 0.7 * j) * (1.0 - smoothstep(0.22, 0.60, t)) + vec3(CX, 0.33, 0.0);
				v.y += 9.5 * t - 17.0 * t * t;
				v.x -= s * t * 0.8;
			} else v *= 1.0 - smoothstep(0.55, 0.765, t);
			v = m * v;
			v.x += s * (-0.16 * back_ + 0.13 * hit) - s * t * (2.2 + 3.0 * r) ;
			v.y += 0.10 * back_ + 0.10 * hit + 6.0 * t * (0.6 + 0.5 * r2) - 21.0 * t * t;
			v.z += 0.75 * smoothstep(0.0, 0.12, k) + 4.0 * t;
		}
	}
	mat3 rel_m = mat3(MODELVIEW_MATRIX) * m;
	rx = normalize(rel_m[0]); ry = normalize(rel_m[1]); rz = normalize(rel_m[2]);
	RELIEF_ON(n);
	VERTEX = morph_shape(v, at);
	NORMAL = m * n;
	bk_light.a = 0.0;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * NORMAL), step(0.9, piece));
}
float disc(vec2 p, vec2 c, vec2 r, float px) { return smoothstep(px, -px, (length((p - c) / r) - 1.0) * min(r.x, r.y)); }
float heart(vec2 p) { p.x = abs(p.x); p.y -= 0.75 * p.x - 0.9 * p.x * p.x; return length(p) - 0.115; }
// air going up in it: xy on the glass, how close they are
float bubbles(vec2 p, float f, float px) {
	vec2 g = p * f;
	float cl = floor(g.x), h = bk_h(cl * 0.37 + sd);
	g.y -= clock * (0.45 + 0.5 * h) * f * 0.16 + heat_t * 0.12 + h * 9.0;
	float h2 = bk_h(floor(g.y) * 0.71 + cl * 1.9 + sd);
	vec2 q = vec2(fract(g.x), fract(g.y)) - 0.5 - 0.22 * vec2(sin(h2 * 50.0), cos(h2 * 31.0));
	float r = 0.10 + 0.13 * h2;
	return step(0.35, h2) * smoothstep(r + px * f, r - px * f, length(q)) * (0.55 + 0.9 * smoothstep(0.0, r, length(q - vec2(-0.05, 0.05))));
}
void fragment() {
	vec3 col = inst.rgb;
	col = max(mix(vec3(dot(col, vec3(0.3, 0.59, 0.11))), col, 1.18), 0.0) * 0.96;                            // strong ones: there is foam on all of it
	vec3 c = col, n = normalize(on);
	float px = fwidth(op.x) + fwidth(op.y) * 0.5 + 0.0004;
	float glass = 0.0, gloss = 1.0, rough = 0.35, ov = over_();
	vec3 cream = mix(vec3(1.0, 0.93, 0.80), min(col * 1.5 + 0.12, vec3(1.0)), 0.46 + 0.16 * ov);
	vec3 EMI = vec3(0.0);
	float t = clamp((op.y - Y0) / HI, 0.0, 1.0);
	float a = atan(op.x - CX, op.z);                                         // round it: 0 in front
	int k = bk_kind;
	if (part < 0.5) {                                                       // the mat: its colour, a ring, the mug's shadow on it
		vec2 p = op.xy;
		float e = max(abs(p.x), abs(p.y)), r = length(p);
		c = col * (0.46 + 0.08 * vnoise((p + inst.a * 9.0) * 22.0));
		c = mix(c, col * 0.95, smoothstep(px, -px, abs(e - 0.437) - 0.014));
		vec2 s = p - vec2(0.03, -0.05);
		c *= 1.0 - 0.55 * smoothstep(0.10, -0.06, max(abs(s.x) - 0.38, abs(s.y) - 0.42));
		gloss = 0.0; rough = 0.9;
		EMI = c * 0.22;
	} else if (part > 2.5) {                                                 // foam
		float u = a * 3.0, w = op.y * 9.0;
		float b1 = vnoise(vec2(u * 2.4, w * 1.6) + sd), b2 = vnoise(vec2(u * 7.0, w * 5.0) + sd * 3.0);
		float shade = clamp(0.62 + 0.52 * n.y - 0.18 * n.x + 0.30 * (b1 - 0.5), 0.0, 1.0);
		c = mix(mix(vec3(0.80, 0.62, 0.42), col, 0.42), cream, shade);
		c *= 0.93 + 0.12 * b2;
		vec2 g = vec2(u, w) * 1.7, i = floor(g);
		float h = ihash(i + floor(sd * 9.0));
		c *= 1.0 - 0.20 * step(0.60, h) * smoothstep(0.17, 0.05, length(fract(g) - 0.5 - 0.2 * vec2(sin(h * 40.0), cos(h * 60.0))));
		gloss = 0.15; rough = 0.8;
		EMI = c * 0.26;
	} else if (part > 1.5) {
		c = k == 6 ? col * vec3(0.72, 0.58, 0.50) : k == 3 ? col * 0.75 : col * 0.95;
		glass = k == 0 || k == 2 || k == 5 ? 0.6 : 0.0;
		EMI = c * (0.15 + 0.2 * glass);
	} else {
		float R = girth(k, t);
		vec2 p = vec2(a * R, op.y);                                         // unrolled
		float lit = clamp(0.5 - 0.42 * n.x + 0.25 * n.y, 0.0, 1.0), rim = 1.0 - clamp(n.z, 0.0, 1.0);
		if (k == 0) {
			float f = a * 1.90986 + 0.5, fi = floor(f), ff = f - fi - 0.5;     // twelve facets
			float na = fi / 1.90986 + ff * 0.12;
			float cut_ = smoothstep(0.80, 0.76, t) * smoothstep(0.06, 0.10, t);
			vec3 nf = vec3(sin(na), 0.10, cos(na));
			n = normalize(mix(n, nf, cut_));
			float ed = smoothstep(0.06 + px * 4.0, 0.06, 0.5 - abs(ff)) * cut_;
			c = col * (0.66 + 0.55 * fract(fi * 0.618 + 0.35)) + vec3(0.05, 0.0, 0.03);
			c = mix(c, col * 0.6 + 0.4, ed * 0.5);
			c += vec3(1.0, 0.75, 0.85) * bubbles(p, 10.0, px) * 0.22;
			glass = 1.0;
		} else if (k == 1) {
			c = col * (0.90 + 0.12 * vnoise(p * 34.0));
			float bd = max(smoothstep(px, -px, abs(t - 0.13) - 0.035), smoothstep(px, -px, abs(t - 0.78) - 0.030));
			c = mix(c, col * 0.34, bd);
			float hh = heart(p - vec2(-0.01, -0.165));
			c = mix(c, col * 0.34, smoothstep(px, -px, hh - 0.018));
			c = mix(c, vec3(0.88, 0.95, 1.0), smoothstep(px, -px, hh));
			gloss = 1.3;
		} else if (k == 2) {
			vec2 g = vec2(a * 1.75, (t - 0.12) * 3.5);
			g.x += 0.5 * mod(floor(g.y), 2.0);
			vec2 q = fract(g) - 0.5;
			float r = length(q), in_ = smoothstep(0.46, 0.40, r) * step(0.12, t) * step(t, 0.98 );
			c = mix(vec3(1.0, 0.44, 0.015), col * vec3(1.05, 0.90, 0.50), clamp(0.35 + 0.9 * (q.y * 0.5 + 0.5) - 0.4 * rim, 0.0, 1.0));
			c = mix(col * vec3(1.0, 0.70, 0.28), c, in_);
			c += vec3(1.0, 0.85, 0.45) * smoothstep(0.05 + px * 3.0, 0.0, abs(r - 0.42)) * 0.35 * smoothstep(-0.1, 0.4, -q.y + q.x) * step(0.12, t);
			c += vec3(1.0, 0.9, 0.55) * bubbles(p, 12.0, px) * 0.40;
			n = normalize(n + vec3(-q * 0.9 * in_, 0.0));
			glass = 1.0;
		} else if (k == 3) {
			c = col;
			vec2 g = p * 15.0, i = floor(g);
			float h = ihash(i + 7.0), r = 0.10 + 0.16 * fract(h * 9.0);
			c = mix(c, vec3(0.90, 1.0, 0.96), step(0.45, h) * smoothstep(r + px * 15.0, r - px * 15.0, length(fract(g) - 0.5 - 0.2 * vec2(sin(h * 40.0), cos(h * 60.0)))) * 0.85);
			c = mix(c, col * 0.22, max(smoothstep(0.905, 0.925, t), smoothstep(0.075, 0.055, t)));
			gloss = 1.6;
		} else if (k == 4) {                                                // it looks about, blinks, and its moustache twitches
			c = col * (0.92 + 0.10 * vnoise(p * 20.0));
			vec2 q = p - vec2(0.0, -0.10);
			float look = 0.018 * sin(floor(clock * 0.6 + sd) * 2.3), shut = smoothstep(0.93, 0.97, fract(clock * 0.23 + sd * 0.17));
			vec2 e = vec2(abs(q.x) - 0.105, q.y - 0.055);
			float ey = disc(e, vec2(0.0), vec2(0.078, 0.092 * (1.0 - 0.9 * shut)), px);
			c = mix(c, col * 0.42, disc(e, vec2(0.0, -0.004), vec2(0.094, 0.108), px) * 0.8);
			c = mix(c, vec3(1.0, 0.97, 0.94), ey);
			c = mix(c, vec3(0.05, 0.02, 0.08), ey * disc(vec2(q.x - sign(q.x) * 0.105 - look, e.y), vec2(0.0, -0.006), vec2(0.040, 0.048), px));
			float sm = length((q - vec2(0.0, -0.095)) * vec2(1.0, 1.12));
			float mo = smoothstep(px, -px, max(sm - 0.125, q.y + 0.105));                // a grin
			c = mix(c, vec3(0.13, 0.02, 0.10), mo);
			c = mix(c, vec3(1.0, 0.36, 0.42), mo * disc(q, vec2(0.0, -0.215), vec2(0.070, 0.045), px));
			c = mix(c, mix(col, vec3(1.0, 0.45, 0.60), 0.6), 0.7 * disc(vec2(abs(q.x) - 0.205, q.y + 0.065), vec2(0.0), vec2(0.040, 0.034), px));
			gloss = 1.2;
		} else if (k == 5) {
			float f = a * 1.75 + t * 0.9, ff = fract(f) - 0.5;
			c = mix(col * vec3(0.55, 0.72, 0.4), col * vec3(1.05, 1.15, 0.9), smoothstep(-0.45, 0.35, -ff) );
			c = mix(c, vec3(0.95, 1.0, 0.65), smoothstep(0.07 + px * 3.0, 0.0, abs(ff + 0.22)) * 0.45);
			n = normalize(n + vec3(ff * 1.3, 0.0, 0.0));
			c += vec3(0.8, 1.0, 0.5) * bubbles(p, 10.0, px) * 0.20;
			glass = 0.9;
		} else {
			float f = a * 1.90986 + 0.5, fi = floor(f), ff = f - fi - 0.5;
			c = col * (0.78 + 0.34 * fract(fi * 0.618 + 0.2)) * (0.80 + 0.34 * vnoise(vec2(p.x * 60.0, p.y * 6.0 + fi * 3.0)));
			c *= 1.0 - 0.60 * smoothstep(0.05 + px * 4.0, 0.03, 0.5 - abs(ff));
			float hp = min(abs(t - 0.16), abs(t - 0.74)) - 0.052;
			c *= 1.0 - 0.45 * smoothstep(0.05, 0.0, hp);
			float on_ = smoothstep(px, -px, hp);
			c = mix(c, mix(vec3(0.42, 0.14, 0.05), vec3(1.0, 0.66, 0.36), pow(0.5 + 0.5 * cos((a + 0.55) * 2.2), 3.0)), on_);
			gloss = mix(0.25, 0.8, on_); rough = 0.7;
		}
		c *= 0.62 + 0.55 * lit;                                               // round
		if (glass > 0.0) c = mix(c, col * col * 0.75, smoothstep(0.55, 1.0, rim) * 0.7);
		else c *= 1.0 - 0.45 * smoothstep(0.55, 1.0, rim);
		EMI = c * (0.18 + glass * (0.30 + 0.05 * heat * beat));
		// foam that has come over the edge
		float dr = 0.0;
		for (int i = 0; i < 2; i++) {
			float g = a * (i == 0 ? 2.1 : 3.4) + sd * (i == 0 ? 1.0 : 2.7), gi = floor(g), h = bk_h(gi * 0.77 + sd + float(i) * 5.0);
			float len = 0.022 + (0.02 + 0.05 * h) * step(0.62, h) + ov * step(0.45, h) * (0.02 + 0.30 * h) * (0.75 + 0.25 * sin(clock * (0.7 + h) + h * 20.0));
			float wd = 0.26 + 0.08 * h, x = (fract(g) - 0.5) / wd;
			dr = max(dr, len * sqrt(max(1.0 - x * x, 0.0)));
		}
		float fo = op.y - (Y0 + HI - dr);
		c = mix(c, c * 0.55, smoothstep(-0.045, 0.0, fo));
		float is_ = smoothstep(-px, px, fo);
		if (is_ > 0.0) {
			vec3 fc = mix(mix(vec3(0.80, 0.62, 0.42), col, 0.40), cream, clamp(0.35 + 0.5 * lit + fo * 5.0, 0.0, 1.0)) * (0.92 + 0.12 * vnoise(p * 40.0));
			c = mix(c, fc, is_);
			EMI = mix(EMI, fc * 0.24, is_);
			gloss = mix(gloss, 0.15, is_);
			glass *= 1.0 - is_;
		}
	}
	NORMAL = RELIEF(n);
	if (gloss > 0.0) {
		vec2 wq = (n.xy - vec2(-0.52, 0.04)) * vec2(1.0, 0.30);
		float win = smoothstep(0.13, 0.09, max(abs(wq.x), abs(wq.y)));
		float g1 = pow(max(dot(n, normalize(vec3(0.62, 0.12, 0.62))), 0.0), 60.0);
		EMI += vec3(1.0, 0.97, 0.90) * gloss * (win * 0.26 + g1 * 0.14);
	}
	vec3 ALB = c * (1.0 - 0.40 * glass);
	ROUGHNESS = rough;
	SPECULAR = 0.45;
	if (dying > 0.5) EMI += (vec3(1.0, 0.85, 0.5) * 0.9 + col * 0.4) * exp(-abs(gone - 0.225) * 45.0) * (part > 0.5 ? 1.0 : 0.0);
	block_fire(ALB, EMI, op.xy, inst.a * 57.0, 0.3, armed * step(0.9, piece));
	EMI += col * piece * 0.10;
	EMI = mix(EMI, inst.rgb * 1.6 + 0.35, turn * 0.8);
	block_even(ALB, EMI);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALB *= mix(vec3(0.62), col, 0.25) + 0.12;                              // (white foam and all: paler still there)
	EMI *= 0.88;
#endif
	block_end(ALB, EMI, op, on);
	ALBEDO = ALB;
	EMISSION = EMI;
}
