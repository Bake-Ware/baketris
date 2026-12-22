shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// What the score, the hold and the next stand on (view/plates.gd): ten things made of what the themes
// are made of. The quad is a margin (0.35 blocks) bigger all round, for the shadow it throws.
#include "common.gdshaderinc"
global uniform vec4 boom_at;
global uniform vec4 boom_col;
uniform int how = 0;
uniform vec4 base : source_color = vec4(0.05, 0.05, 0.06, 1.0);
uniform vec3 line : source_color = vec3(0.4);
uniform vec3 accent : source_color = vec3(1.0, 0.7, 0.2);
uniform vec4 slot : source_color = vec4(0.02, 0.02, 0.03, 1.0);
uniform float rad = 0.1;
varying flat vec3 sz;                    // (the node's scale) half its size; over half: pieces lie in it
varying vec2 wp;
float box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void vertex() {
	sz = vec3(length(MODEL_MATRIX[0].xyz) * 0.5 - 0.35, length(MODEL_MATRIX[1].xyz) * 0.5 - 0.35, length(MODEL_MATRIX[2].xyz) - 1.0);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy;
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * (sz.xy + 0.35);
	p.y = -p.y;
	vec2 b = sz.xy;
	float px = fwidth(p.x) * 0.8 + 0.001;
	float r = how == 6 ? max(rad, 0.45) : how == 0 || how == 4 ? 0.12 : how == 5 || how == 7 ? 0.05 : min(rad, 0.6);
	float d = box(p, b, r);
	float n = 0.5, fine = 0.5;
	if (how == 0 || how == 2 || how == 4 || how == 5 || how == 7) { n = vnoise(p * 3.0 + 7.0); fine = vnoise(p * vec2(23.0, 19.0)); }
	if (how == 5) d += (n - 0.5) * 0.10 + (fine - 0.5) * 0.05;                      // chipped
	if (how == 2) {                                                                // torn off a roll: a row of bites down both ends
		vec2 q = vec2(abs(p.x) - b.x, abs(fract(p.y * 2.2 + 0.5) - 0.5) / 2.2);
		d = max(d, 0.12 - length(q));
	}
	float a = smoothstep(px, -px, d);
	vec3 c = base.rgb;
	float up = p.y / b.y;                                                          // -1 the bottom, 1 the top
	float in_ = -d;
	vec2 g = vec2(dFdx(d), -dFdy(d));
	float lit = dot(normalize(g + vec2(0.00001)), normalize(vec2(-0.5, 1.0)));       // which way its edge faces: to the light, 1
	vec3 glow = vec3(0.0);
	if (how == 0) {                                                                // stamped plate, riveted on
		float br = vnoise(vec2(p.x * 1.2, p.y * 34.0));
		c *= 0.78 + 0.34 * br + 0.10 * up;
		c += line * 0.5 * smoothstep(0.72, 0.9, n) * fine * 0.5;                       // worn
		float bev = smoothstep(0.13, 0.05, in_);
		c = mix(c, c * (1.0 + 1.1 * lit) + 0.03 * max(lit, 0.0), bev);
		c *= 1.0 - 0.55 * smoothstep(0.035, 0.0, abs(in_ - 0.17));
		vec2 q = abs(p) - b + 0.33;
		float rv = length(q);
		c = mix(c, mix(base.rgb, line, 0.75) * (1.0 + 0.9 * dot(q * sign(p), vec2(-0.5, 1.0)) / 0.13), smoothstep(0.13 + px, 0.13 - px, rv));
		c *= 1.0 - 0.45 * smoothstep(0.045, 0.0, abs(rv - 0.155));
	} else if (how == 1) {                                                         // glass, a lit tube bent round inside it
		c *= 0.75 + 0.5 * exp(-(up - 0.55) * (up - 0.55) * 26.0) + 0.15 * up;
		float t = abs(in_ - 0.20);
		float fl = 0.88 + 0.12 * sin(clock * 21.0) * step(0.93, hash21(vec2(floor(clock * 9.0), 3.0)));
		float gap = smoothstep(0.10, 0.2, abs(p.x - b.x * 0.35));                      // where its ends come in
		glow = (line * exp(-t * t * 90.0) * 0.40 + mix(line, vec3(1.0), 0.65) * smoothstep(0.045 + px, 0.045 - px, t)) * fl * gap;
	} else if (how == 2) {                                                         // printed paper
		c *= 0.95 + 0.06 * fine + 0.03 * n;
		float ru = min(abs(abs(p.y) - b.y + 0.16), abs(abs(p.y) - b.y + 0.24) + 0.012);
		c = mix(c, mix(line * 0.6, c, 0.25), smoothstep(0.022 + px, 0.022 - px, ru) * step(abs(p.x), b.x - 0.35) * 0.8);
		c *= 1.0 - 0.12 * smoothstep(0.06, 0.0, in_);
	} else if (how == 3) {                                                         // a screen
		c *= 0.86 + 0.14 * step(0.5, fract(p.y * 7.0));
		c += line * 0.05 * (0.5 + 0.5 * up);
		vec2 q = b - abs(p);
		float ed = smoothstep(0.07 + px, 0.07 - px, in_);
		float co = step(min(q.x, q.y), 0.16) * step(max(q.x, q.y), 0.75);             // its corners marked
		c = mix(c, line, max(ed * 0.75, co));
	} else if (how == 4) {                                                         // a board of flaps: the case
		c *= 0.92 + 0.10 * up + 0.05 * fine;
		float bev = smoothstep(0.10, 0.02, in_);
		c = mix(c, mix(c, line, 0.6) * (1.0 + 0.7 * lit), bev);
		vec2 q = abs(p) - b + 0.26;
		float s = length(q);
		float sl = abs(dot(q, vec2(0.7, 0.7)));
		c = mix(c, line * 0.8 * (0.35 + 0.65 * smoothstep(0.012, 0.03, sl)), smoothstep(0.085 + px, 0.085 - px, s));
	} else if (how == 5) {                                                         // stone, a line cut round it
		c *= 0.80 + 0.22 * n + 0.14 * fine + 0.07 * up;
		float t = in_ - 0.20;
		c *= 1.0 - 0.45 * smoothstep(0.035 + px, 0.0, abs(t));
		c *= 1.0 + 0.22 * smoothstep(0.03, 0.0, abs(t - 0.05 * lit));
		c = mix(c, c * (1.0 + 0.55 * lit), smoothstep(0.09, 0.0, in_));
	} else if (how == 6) {                                                         // soft, blown up
		float h = smoothstep(0.0, 0.42, in_);
		c = mix(c, line, 0.30 * (1.0 - h));
		c *= 1.0 + 0.55 * lit * (1.0 - h) + 0.07 * up;
		vec2 q = p - vec2(-b.x + 0.55, b.y - 0.24);
		c += 0.16 * smoothstep(0.10, 0.04, box(q, vec2(0.30, 0.03), 0.03)) * step(0.35, rad);
	} else if (how == 7) {                                                         // a slate in a wooden frame, wiped more than once
		float fr = smoothstep(0.20 + px, 0.20 - px, in_);
		float sm = fbm(vec2(p.x * 0.9 + p.y * 0.7, p.y * 2.4) + 3.0);
		c += vec3(0.055) * smoothstep(0.35, 0.8, sm) * (0.6 + 0.4 * fine);
		vec3 wood = mix(line, vec3(0.20, 0.12, 0.07), 0.6) * (0.55 + 0.5 * vnoise(abs(p.x) - b.x > abs(p.y) - b.y ? p * vec2(9.0, 0.8) : p * vec2(0.8, 9.0)));
		c = mix(c, wood * (1.0 + 0.5 * lit), fr);
		c *= 1.0 - 0.5 * smoothstep(0.06, 0.0, in_ - 0.20) * step(0.20, in_);
	} else if (how == 8) {                                                         // glass
		a *= 0.90;
		c += line * 0.10 * smoothstep(0.4, 1.0, up) + 0.035 * smoothstep(0.03, 0.0, abs(fract((p.x + p.y * 0.8) * 0.11 + 0.2) - 0.5) - 0.13);
		glow = line * (smoothstep(0.035 + px, 0.035 - px, in_) * 0.85 + exp(-in_ * 7.0) * 0.16);
		vec2 q = b - abs(p);
		glow += mix(line, vec3(1.0), 0.6) * step(min(q.x, q.y), 0.07) * step(max(q.x, q.y), 0.40);
	} else {                                                                       // a sign with bulbs round it
		float t = in_ - 0.19;
		c *= 0.85 + 0.2 * up;
		vec3 rim = mix(line, vec3(0.0), 0.35);
		c = mix(c, rim * (0.7 + 0.5 * lit), step(in_, 0.38));
		c = mix(c, line, smoothstep(0.03, 0.01, abs(in_ - 0.385)));
		vec2 q = abs(p);
		bool side = b.x - q.x < b.y - q.y;
		float len = side ? b.y - 0.19 : b.x - 0.19;
		float along = side ? p.y : p.x;
		float cn = max(1.0, floor(len * 2.0 / 0.52 + 0.5));
		float st = len * 2.0 / cn;
		float id = floor((along + len) / st + 0.5);
		vec2 bp = vec2((along + len) - id * st, t);
		float on_ = step(0.5, fract((id + (side ? 1.0 : 0.0) + floor(clock * 2.2)) * 0.5 + 0.1));
		float br = length(bp);
		vec3 lamp = mix(vec3(1.0, 0.72, 0.34), accent, 0.25);
		c = mix(c, lamp * mix(0.42, 1.25, on_) * (1.2 - br * 3.0), smoothstep(0.105 + px, 0.105 - px, br));
		glow = lamp * on_ * exp(-br * br * 30.0) * 0.38 * (1.0 + 0.4 * beat);
	}
	if (sz.z > 0.5) {                                                              // the pieces lie in it: a dark place each of its own
		vec2 e = b - (how == 9 ? 0.52 : how == 7 ? 0.30 : 0.34);
		float s = box(p, e, min(r, 0.35));
		vec3 deep = slot.rgb * (0.80 + 0.25 * smoothstep(0.6, -0.8, p.y / e.y));
		deep *= 1.0 - 0.45 * smoothstep(-0.28, 0.0, s) * smoothstep(-0.2, 0.6, lit * 0.5 + 0.3);
		float ins = smoothstep(px, -px, s);
		c = mix(c, deep, ins);
		glow *= 1.0 - ins;
		c = mix(c, mix(c, line, 0.5), smoothstep(0.03 + px, 0.03 - px, abs(s)) * (how == 5 || how == 0 ? 0.35 : 0.8));
	}
	c += glow;
	if (boom_at.w > 0.001) {
		vec2 e = boom_at.xy - wp;
		c += (c + 0.04) * boom_col.rgb * boom_at.w * 0.8 / (1.0 + dot(e, e) * 0.02);
	}
	// and what it throws on what is behind it
	float sh = smoothstep(0.34, -0.10, box(p + vec2(-0.04, 0.10), b, r + 0.05)) * 0.55;
	ALPHA = a + sh * (1.0 - a);
	ALBEDO = c * a / max(ALPHA, 0.001);
}
