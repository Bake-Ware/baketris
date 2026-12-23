shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// What stands on the counter. kind 0: a milkshake; 1: a sundae... the salt; 2: the pepper; 3: a pie under its glass
uniform int kind = 0;
uniform vec4 tint : source_color = vec4(1.0, 0.5, 0.6, 1.0);
uniform float hop = 0.0;
float bx(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float sg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
vec3 chr(float y) { return y > 0.0 ? mix(vec3(0.90, 0.96, 1.0), vec3(0.13, 0.24, 0.42), smoothstep(0.0, 0.8, y)) : mix(vec3(0.05, 0.03, 0.05), vec3(0.85, 0.52, 0.40), smoothstep(0.0, -0.9, y)); }
void ov(inout vec3 c, inout float a, vec3 k, float d, float px, float o) { float m = smoothstep(px, -px, d) * o; c = mix(c, k, m / max(a + m - a * m, 0.0001)); a = a + m - a * m; }
void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y) * 2.0;                 // x -1..1, y 0..2
	float px = fwidth(p.x) * 1.2, a = 0.0; vec3 c = vec3(0.0), t = lin(tint.rgb);
	if (kind == 0) {
		float w = 0.20 + 0.20 * smoothstep(0.25, 1.35, p.y), q = p.x / w;
		ov(c, a, chr(p.x * 1.5) * 0.8, length((p - vec2(0.0, 0.06)) * vec2(1.0, 4.5)) - 0.30, px, 1.0);
		ov(c, a, vec3(0.8, 0.9, 1.0), max(abs(p.x) - 0.06, abs(p.y - 0.18) - 0.14), px, 0.8);
		float g = max(abs(p.x) - w, abs(p.y - 0.78) - 0.55);
		float fl = 0.5 + 0.5 * cos(asin(clamp(q, -1.0, 1.0)) * 7.0);
		ov(c, a, t * (0.55 + 0.45 * fl) * (1.0 - 0.35 * q * q) + 0.05, g, px, 1.0);
		c += vec3(1.0) * smoothstep(0.10, 0.0, abs(q + 0.55)) * smoothstep(px, -px, g) * 0.45;
		ov(c, a, mix(vec3(0.85, 0.12, 0.16), vec3(0.97), step(0.5, fract((p.y + p.x) * 5.0))), sg(p, vec2(0.08, 1.2), vec2(0.36, 1.98)) - 0.045, px, 1.0);
		for (int i = 0; i < 3; i++) { float f = float(i); float r = length((p - vec2(0.05 * sin(f * 2.6), 1.38 + 0.14 * f)) * vec2(1.0, 1.35)) - (0.40 - 0.11 * f); ov(c, a, vec3(0.98, 0.93, 0.86) * (0.72 + 0.35 * smoothstep(-0.2, 0.25, p.y - 1.38 - 0.14 * f - 0.4 * p.x)), r + 0.02 * sin(atan(p.x, p.y - 1.4) * 9.0), px, 1.0); }
		ov(c, a, vec3(0.75, 0.02, 0.06) + 0.7 * smoothstep(0.05, 0.0, length(p - vec2(-0.06, 1.83))), length(p - vec2(-0.02, 1.79)) - 0.115, px, 1.0);
		ov(c, a, vec3(0.15, 0.25, 0.05), sg(p, vec2(0.0, 1.88), vec2(0.10, 2.0)) - 0.015, px, 1.0);
	} else if (kind < 3) {                                       // two small fellows of glass and chrome, with hats on; they dance
		p.y -= 0.30 * abs(hop); float an = hop * 0.22; p = vec2(p.x * cos(an) - (p.y - 0.4) * sin(an), p.x * sin(an) + (p.y - 0.4) * cos(an) + 0.4);
		float w = 0.40 - 0.07 * smoothstep(0.0, 1.0, p.y), q = p.x / w;
		ov(c, a, (kind == 1 ? vec3(0.93, 0.94, 0.97) : vec3(0.13, 0.10, 0.11) + 0.12 * vnoise(p * 30.0)) * (1.0 - 0.45 * q * q), bx(p - vec2(0.0, 0.55), vec2(w, 0.52), 0.10), px, 1.0);
		c += vec3(0.9) * smoothstep(0.10, 0.0, abs(q + 0.62)) * step(abs(p.y - 0.55), 0.42) * 0.5;
		float cap = max(length((p - vec2(0.0, 1.06)) * vec2(1.0, 1.15)) - 0.36, 1.06 - p.y);                 // a round cap with holes
		ov(c, a, mix(vec3(0.92, 0.95, 1.0), vec3(0.20, 0.26, 0.36), smoothstep(-0.25, 0.36, p.x + 0.35 * (1.2 - p.y))), min(cap, bx(p - vec2(0.0, 1.06), vec2(0.38, 0.055), 0.03)), px, 1.0);
		ov(c, a, vec3(0.04), min(length(p - vec2(0.0, 1.30)), min(length(p - vec2(-0.14, 1.24)), length(p - vec2(0.14, 1.24)))) - 0.032, px, 1.0);
		vec3 ink = kind == 1 ? vec3(0.05) : vec3(0.98);
		float ey = length(vec2(abs(p.x) - 0.14, p.y - 0.70)) - 0.055; float bl = step(0.96, fract(clock * 0.31 + float(kind) * 0.4)); if (bl > 0.5) ey = max(abs(p.y - 0.70) - 0.012, abs(abs(p.x) - 0.14) - 0.05);
		ov(c, a, ink, ey, px, 1.0); ov(c, a, ink, max(abs(p.y - 0.50 - 2.2 * p.x * p.x) - 0.018, abs(p.x) - 0.13), px, 1.0);
		ov(c, a, vec3(1.0, 0.35, 0.40), length(vec2(abs(p.x) - 0.25, p.y - 0.56)) - 0.05, px, 0.6);
		ov(c, a, t, bx(p - vec2(0.0, 0.22), vec2(0.10, 0.06), 0.02), px, 1.0); ov(c, a, t, abs(abs(p.x) - 0.13) + abs(p.y - 0.22) * 0.8 - 0.10, px, 1.0);      // a bow tie
	} else {
		ov(c, a, chr(p.x * 1.2) * 0.8, max(abs(p.y - 0.10) - 0.05, abs(p.x) - 0.85), px, 1.0); ov(c, a, chr(p.x * 5.0) * 0.7, max(abs(p.x) - 0.12, abs(p.y - 0.05) - 0.07), px, 1.0);
		float e = length((p - vec2(0.0, 0.16)) * vec2(1.0, 1.9)) - 0.68; ov(c, a, mix(vec3(0.52, 0.26, 0.08), vec3(0.86, 0.55, 0.22), smoothstep(0.1, 0.5, p.y)), max(e, 0.16 - p.y), px, 1.0);
		float la = max(max(abs(fract((p.x + p.y * 1.6) * 4.0) - 0.5), abs(fract((p.x - p.y * 1.6) * 4.0) - 0.5)) - 0.36, 0.0); c = mix(c, t * 0.6, step(la, 0.0) * smoothstep(px, -px, e + 0.05) * step(0.27, p.y));
		float gl = length((p - vec2(0.0, 0.15)) * vec2(1.0, 0.95)) - 0.80; float in_ = step(0.15, p.y);
		ov(c, a, vec3(0.75, 0.90, 1.0), max(gl, 0.15 - p.y), px, 0.13); ov(c, a, vec3(0.9, 0.97, 1.0), max(abs(gl) - 0.012, 0.15 - p.y), px, 0.6);
		ov(c, a, vec3(1.0), max(abs(gl + 0.12) - 0.03, abs(p.x + 0.45) - 0.16) , px, 0.6 * in_); ov(c, a, chr(p.x * 8.0), length(p - vec2(0.0, 1.03)) - 0.08, px, 1.0);
	}
	ALBEDO = shown(c); ALPHA = a;
}
