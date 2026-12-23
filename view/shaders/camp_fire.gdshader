shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_premul_alpha, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// kind 0: the fire in its ring of stones, a stick with two marshmallows over it; 1: the flames along a cleared row; 2: a fox by the fire
global uniform vec4 piece_at;
uniform int kind = 0;
uniform float tall = 1.0;
uniform float on_ = 0.0;
uniform float wake = 0.0;
float sg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
void ov(inout vec3 c, inout float a, vec3 k, float d, float px, float o) { float m = smoothstep(px, -px, d) * o; c = mix(c, k * 1.0, m) ; c = c; a = a + m - a * m; }
vec4 flame(vec2 p, float w, float h, float sd) {                   // p.y 0 its foot
	float y = p.y / h; if (y < -0.05 || y > 1.35) return vec4(0.0);
	float t = clock * 1.9 + heat_t * 0.5;
	float sw = (vnoise(vec2(p.y * 0.55 - t, sd)) - 0.5) * 1.5 * y + (vnoise(vec2(p.y * 1.5 - t * 1.7, sd + 5.0)) - 0.5) * 0.7 * y;
	float x = (p.x + sw * w * 0.8) / w;
	float n = vnoise(vec2(p.x * 1.1 + sd, p.y * 0.75 - t * 1.5)) * 0.6 + vnoise(vec2(p.x * 2.7, p.y * 1.7 - t * 2.6) + sd) * 0.4;
	float shape = 1.0 - abs(x) / (0.12 + 0.95 * sqrt(max(1.0 - y, 0.0)) * smoothstep(-0.25, 0.25, y)) ;
	float f = shape * 1.15 + (n - 0.62) * (0.8 + 1.7 * y) - y * 0.28;
	if (f <= 0.0) return vec4(0.0);
	vec3 c = f < 0.22 ? mix(vec3(0.85, 0.08, 0.01), vec3(1.0, 0.30, 0.02), f / 0.22) : (f < 0.55 ? mix(vec3(1.0, 0.30, 0.02), vec3(1.0, 0.70, 0.14), (f - 0.22) / 0.33) : mix(vec3(1.0, 0.70, 0.14), vec3(1.0, 0.95, 0.66), min((f - 0.55) / 0.5, 1.0)));
	return vec4(c, smoothstep(0.0, 0.14, f));
}
void fragment() {
	vec3 c = vec3(0.0); float a = 0.0;
	if (kind == 0) {
		vec2 p = vec2((UV.x - 0.5) * 9.0, (1.0 - UV.y) * 15.0); float px = fwidth(p.x) * 1.2;
		float gl = exp(-length((p - vec2(0.0, 1.8 + tall)) * vec2(1.0, 0.75)) * (0.62 - 0.08 * tall)) * 0.55 * min(tall, 2.2) * smoothstep(4.5, 3.0, abs(p.x)) * smoothstep(0.0, 1.0, p.y);
		for (int i = 0; i < 6; i++) { float f = float(i), an = f * 0.62 + 0.0; vec2 q = p - vec2(-2.6 + f * 1.04, 1.02 + 0.30 * sin(an)); float d = length(q * vec2(0.9, 1.25)) - 0.52; ov(c, a, vec3(0.16, 0.13, 0.12) + vec3(0.5, 0.2, 0.05) * smoothstep(0.0, 0.5, q.y) * tall * 0.4, d, px, 1.0); }      // stones at the back
		for (int k = -1; k <= 1; k += 2) { float d = sg(p, vec2(-2.1 * float(k), 0.95), vec2(1.2 * float(k), 2.35)) - 0.36; vec2 q = p; float em = smoothstep(0.45, 0.75, vnoise(q * vec2(4.0, 7.0) + vec2(0.0, clock * 0.4))); ov(c, a, mix(vec3(0.075, 0.035, 0.020), vec3(1.0, 0.30, 0.04), em * 0.85), d, px, 1.0); }
		vec4 f = flame(p - vec2(-0.2, 1.1), 1.75 + 0.35 * tall, 3.3 + 3.0 * tall, 3.0); c = mix(c, f.rgb, f.a); a = max(a, f.a);
		f = flame(p - vec2(0.75, 1.0), 1.05, 2.0 + 1.7 * tall, 11.0); c = mix(c, f.rgb, f.a * 0.9); a = max(a, f.a * 0.9);
		f = flame(p - vec2(-1.05, 1.0), 0.95, 1.7 + 1.5 * tall, 23.0); c = mix(c, f.rgb, f.a * 0.9); a = max(a, f.a * 0.9);
		for (int i = 0; i < 7; i++) { float g = float(i); vec2 q = p - vec2(-3.05 + g * 1.02, 0.62 - 0.32 * sin(g * 0.52)); float d = length(q * vec2(0.88, 1.2)) - 0.56 - 0.05 * vnoise(q * 3.0 + g); ov(c, a, mix(vec3(0.10, 0.09, 0.10), vec3(0.32, 0.25, 0.21), ihash(vec2(g, 2.0))) * (0.45 + 0.8 * smoothstep(-0.4, 0.4, q.y)) + vec3(0.9, 0.34, 0.08) * smoothstep(0.12, 0.5, q.y) * 0.6, d, px, 1.0); }
		// the stick
		vec2 s0 = vec2(4.3, 1.2), s1 = vec2(0.95, 4.05 + 0.10 * sin(clock * 0.9)); ov(c, a, vec3(0.30, 0.15, 0.06), sg(p, s0, s1) - 0.055, px, 1.0);
		vec2 d_ = normalize(s1 - s0); for (int i = 0; i < 2; i++) { vec2 q = p - (s1 - d_ * (0.35 + 0.72 * float(i))); q = vec2(dot(q, d_), dot(q, vec2(-d_.y, d_.x))); vec2 b = abs(q) - vec2(0.27, 0.27) + 0.12; float d = length(max(b, 0.0)) - 0.12; ov(c, a, mix(vec3(1.0, 0.93, 0.84), vec3(0.72, 0.36, 0.12), smoothstep(0.1, 0.3, q.x + 0.2 * vnoise(p * 6.0) + 0.05 * tall)) * (0.75 + 0.3 * smoothstep(-0.2, 0.2, q.y)), d, px, 1.0); }
		c = shown(c) * a + shown(vec3(1.0, 0.42, 0.10) * gl) * (1.0 - a);
		ALBEDO = c; ALPHA = a;
	} else if (kind == 1) {
		vec2 p = vec2((UV.x - 0.5) * 11.0, (1.0 - UV.y) * 6.0);
		float e = smoothstep(5.4, 4.6, abs(p.x));
		float n = vnoise(vec2(p.x * 1.5, p.y * 0.8 - clock * 6.0)) * 0.6 + vnoise(vec2(p.x * 3.7, p.y * 1.9 - clock * 9.0)) * 0.4;
		float y = p.y / (0.6 + 5.0 * on_), f = (1.0 - y) * 1.0 + (n - 0.62) * 1.9 * smoothstep(0.0, 0.3, y); f *= e * step(0.001, on_);
		f *= smoothstep(0.0, 0.15, p.y) * smoothstep(0.0, 0.12, on_);
		if (f > 0.0) { c = f < 0.30 ? mix(vec3(0.85, 0.08, 0.01), vec3(1.0, 0.34, 0.03), f / 0.30) : mix(vec3(1.0, 0.34, 0.03), vec3(1.0, 0.86, 0.42), min((f - 0.30) / 0.55, 1.0)); a = smoothstep(0.0, 0.25, f) * 0.82; }
		ALBEDO = shown(c) * a; ALPHA = a * 0.7;
	} else {                                                                   // the fox, lying, its tail over its feet
		vec2 p = vec2((UV.x - 0.5) * 7.0, (1.0 - UV.y) * 4.2); float px = fwidth(p.x) * 1.2;
		vec3 fu = vec3(0.86, 0.33, 0.07), wh = vec3(0.98, 0.90, 0.80), dk = vec3(0.10, 0.045, 0.035);
		float br = 0.04 * sin(clock * 1.4);
		float li = 0.45 + 0.65 * smoothstep(2.6, -2.2, p.x);                              // the fire is on its left
		float bo = length((p - vec2(0.75, 1.15)) * vec2(0.62, 1.0 - br)) - 1.12;
		ov(c, a, vec3(0.0), length((p - vec2(0.2, 0.22)) * vec2(0.36, 2.4)) - 1.0, px * 4.0, 0.4);
		ov(c, a, fu * li * (0.55 + 0.55 * smoothstep(0.2, 2.2, p.y)) * (0.9 + 0.2 * vnoise(p * vec2(9.0, 15.0))), max(bo, 0.12 - p.y), px, 1.0);
		vec2 h = p - vec2(-1.15, 1.02 + 0.85 * wake + 0.4 * br); 
		for (int k = -1; k <= 1; k += 2) { float fk = float(k); vec2 e = h - vec2(0.62 * fk, 0.62); float tw = 0.18 * fk + 0.2 * step(0.97, sin(clock * 1.7 + fk)); e = vec2(e.x * cos(tw) + e.y * sin(tw), e.y * cos(tw) - e.x * sin(tw)); float d = max(abs(e.x) - 0.34 * (1.0 - e.y / 0.98), -e.y); ov(c, a, fu * li * 0.8, d, px, 1.0); ov(c, a, dk, max(d + 0.10, -(e.y - 0.05)), px, 1.0); }
		if (wake > 0.05) ov(c, a, fu * li * 0.8, sg(p, vec2(-0.6, 0.9), vec2(-1.1, 1.0 + 0.8 * wake)) - 0.62, px, 1.0);
		float hd = min(length(h * vec2(0.86, 1.06)) - 0.92, length((h - vec2(-0.0, -0.42)) * vec2(1.0, 1.0)) - 0.52);
		ov(c, a, fu * li * (0.70 + 0.4 * smoothstep(-0.6, 0.8, h.y)), hd, px, 1.0);
		ov(c, a, wh * li, max(hd + 0.03, h.y + 0.10 - 0.62 * abs(h.x) + 0.0), px, 1.0);
		ov(c, a, dk, length((h - vec2(0.0, -0.62)) * vec2(1.0, 1.3)) - 0.16, px, 1.0); ov(c, a, vec3(0.8), length(h - vec2(-0.05, -0.57)) - 0.035, px, 1.0);
		vec2 look = clamp(vec2(piece_at.x + 9.0, piece_at.y - 2.0) * 0.02, vec2(-0.07), vec2(0.07));
		for (int k = -1; k <= 1; k += 2) { vec2 e = h - vec2(0.36 * float(k), 0.12); float op_ = smoothstep(0.25, 0.7, wake); float shut = abs(e.y + 0.10 - 0.9 * e.x * e.x) - 0.03; shut = max(shut, abs(e.x) - 0.19); ov(c, a, dk, shut, px, 1.0 - op_); ov(c, a, dk, length(e) - 0.20, px, op_); ov(c, a, vec3(1.0, 0.75, 0.25), length(e - look) - 0.13, px, op_); ov(c, a, dk, length(e - look) - 0.075, px, op_); ov(c, a, vec3(1.0), length(e - look - vec2(-0.04, 0.05)) - 0.03, px, op_); }
		vec2 t = p - vec2(0.3, 0.55); float ta = length((t + vec2(0.0, -0.10 * sin(t.x * 1.3 + 0.10 * sin(clock)))) * vec2(0.42, 1.25)) - 0.72; ov(c, a, fu * li * 0.62, ta - 0.05, px, 1.0); ov(c, a, mix(wh, fu, smoothstep(-1.05, -0.65, t.x + 0.12 * sin(t.y * 14.0))) * li * (0.75 + 0.35 * smoothstep(-0.4, 0.5, t.y)), ta, px, 1.0);
		ALBEDO = shown(c) * a; ALPHA = a;
	}
}
