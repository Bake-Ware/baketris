shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// kind 0: a music box on the ground, its cones pumping; 1: the can that goes over a cleared row, its cloud in front of it
uniform int kind = 0;
uniform float on_ = 0.0;
uniform vec4 col : source_color = vec4(1.0);
float bx(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void ov(inout vec3 c, inout float a, vec3 k, float d, float px, float o) { float m = smoothstep(px, -px, d) * o; c = mix(c, k, m / max(a + m - a * m, 0.0001)); a = a + m - a * m; }
void fragment() {
	vec3 c = vec3(0.0); float a = 0.0;
	if (kind == 0) {
		vec2 p = vec2((UV.x - 0.5) * 8.0, (1.0 - UV.y) * 5.0); float px = fwidth(p.x) * 1.2;
		float hop = 0.10 * beat * min(heat, 2.0); p.y -= 0.12 + hop;
		ov(c, a, vec3(0.0), length(vec2(p.x * 0.27, (p.y + hop + 0.05) * 4.0)) - 1.0, px * 3.0, 0.55);
		ov(c, a, vec3(0.10, 0.10, 0.13), abs(bx(p - vec2(0.0, 3.1), vec2(1.9, 0.75), 0.35)) - 0.13, px, step(2.8, p.y));
		float d = bx(p - vec2(0.0, 1.5), vec2(3.4, 1.5), 0.25);
		ov(c, a, vec3(0.02), d - 0.06, px, 1.0);
		ov(c, a, mix(vec3(0.16, 0.16, 0.20), vec3(0.42, 0.42, 0.50), smoothstep(0.0, 3.0, p.y)), d, px, 1.0);
		for (int k = -1; k <= 1; k += 2) {
			vec2 q = p - vec2(2.05 * float(k), 1.25); float r = length(q), pu = 1.0 + 0.10 * beat * min(heat + 0.4, 2.0);
			ov(c, a, vec3(0.70, 0.72, 0.80) * (0.5 + 0.6 * smoothstep(-1.0, 1.0, q.y - q.x)), r - 1.10, px, 1.0);
			ov(c, a, vec3(0.015), r - 0.98, px, 1.0); ov(c, a, vec3(0.11, 0.10, 0.13) * (0.6 + 0.8 * smoothstep(0.9, 0.3, r)), r - 0.88 * pu, px, 1.0);
			ov(c, a, mix(vec3(1.0, 0.15, 0.45), vec3(0.1, 0.8, 0.9), step(0.0, float(k))) * (0.6 + 0.6 * beat * min(heat, 1.5)), abs(r - 0.93) - 0.035, px, 1.0);
			ov(c, a, vec3(0.30, 0.30, 0.36) + 0.4 * smoothstep(0.2, 0.0, length(q - vec2(-0.12, 0.14))), r - 0.36 * pu, px, 1.0);
		}
		ov(c, a, vec3(0.02, 0.02, 0.03), bx(p - vec2(0.0, 1.0), vec2(0.72, 0.52), 0.08), px, 1.0);
		for (int k = -1; k <= 1; k += 2) { vec2 q = p - vec2(0.33 * float(k), 1.0); float an = atan(q.y, q.x) + clock * 2.0 + heat_t; ov(c, a, vec3(0.85) * step(0.35, fract(an * 0.955)), length(q) - 0.18, px, 1.0); }
		float bi = floor((p.x + 2.8) / 0.4), lv = 0.12 + 0.55 * vnoise(vec2(bi * 3.3, clock * 6.0 + heat_t * 3.0)) * min(0.35 + heat * 0.5, 1.4);
		if (abs(p.x) < 2.8) ov(c, a, mix(vec3(0.10, 0.95, 0.45), vec3(1.0, 0.25, 0.20), smoothstep(0.2, 0.6, p.y - 2.15)), max(abs(fract((p.x + 2.8) / 0.4) - 0.5) * 0.4 - 0.13, max(2.15 - p.y - 0.0, p.y - 2.15 - lv)), px, step(p.y, 2.85) * step(0.3, fract(p.y * 9.0)));
	} else {
		vec2 p = vec2((UV.x - 0.5) * 6.0, (UV.y - 0.5) * -6.0); float px = fwidth(p.x) * 1.2; vec3 k = lin(col.rgb);
		// the cloud: grains, thick by the wall
		vec2 q = p - vec2(-1.2, 0.0); float r = length(q * vec2(0.55, 0.8));
		float g = smoothstep(1.25, 0.0, r); float gr = ihash(floor((p + fract(clock * 7.3)) * 13.0));
		c = mix(k, vec3(1.0), 0.45); a = step(gr, g * g * 1.2) * 0.85 * on_;
		vec2 b = p - vec2(0.55, -0.15 + 0.06 * sin(clock * 40.0)); b = vec2(b.x * 0.94 - b.y * 0.34, b.x * 0.34 + b.y * 0.94);
		float d = bx(b - vec2(0.0, -0.9), vec2(0.52, 1.05), 0.14), n = bx(b - vec2(0.0, 0.42), vec2(0.22, 0.22), 0.08);
		float o = on_;
		ov(c, a, vec3(0.01), min(d, n) - 0.08, px, o);
		vec3 st = vec3(0.75, 0.78, 0.85) * (0.35 + 0.8 * smoothstep(0.5, -0.25, b.x) - 0.5 * smoothstep(-0.35, -0.52, b.x));
		ov(c, a, abs(b.y + 0.95) < 0.65 ? k * (0.45 + 0.8 * smoothstep(0.5, -0.25, b.x)) : st, d, px, o);
		ov(c, a, vec3(0.95), max(abs(b.y + 0.95 - 0.5 * b.x) - 0.10, d), px, o); ov(c, a, vec3(0.95), n, px, o);
	}
	ALBEDO = shown(c); ALPHA = a;
}
