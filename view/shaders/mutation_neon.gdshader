shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_add, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// Big signs of bent glass on the towers, no words, only shapes: a fish and its bones, a cup that steams, an eye in a flower, a coil of lightning. They buzz and drop out.
uniform int kind = 0;
uniform float power = 0.0;
uniform float drive = 0.0;
uniform float blast = 99.0;
float sg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(4.0, -4.0); float d = 9.0, d2 = 9.0, t = clock * 0.8;
	if (kind == 0) { vec2 q = p; q.y += 0.12 * sin(q.x * 1.6); d = abs(length(q * vec2(0.62, 1.15) - vec2(-0.12, 0.0)) - 0.78); d = min(d, min(sg(q, vec2(1.05, 0.0), vec2(1.65, 0.62)), min(sg(q, vec2(1.05, 0.0), vec2(1.65, -0.62)), sg(q, vec2(1.65, 0.62), vec2(1.40, 0.0))))); d = min(d, sg(q, vec2(1.65, -0.62), vec2(1.40, 0.0))); d2 = sg(q, vec2(-0.7, 0.0), vec2(1.0, 0.0)); for (int i = 0; i < 3; i++) { float x = -0.25 + 0.36 * float(i), h = 0.42 - 0.09 * float(i); d2 = min(d2, sg(q, vec2(x, -h), vec2(x + 0.12, h))); } d2 = min(d2, abs(length(q - vec2(-0.95, 0.12)) - 0.09)); }
	else if (kind == 1) { vec2 q = p + vec2(0.0, 0.55); d = min(sg(q, vec2(-1.0, 0.45), vec2(1.0, 0.45)), max(abs(length(q - vec2(0.0, 0.45)) - 1.0), q.y - 0.45)); d = min(d, sg(q, vec2(-0.45, -0.72), vec2(0.45, -0.72))); d = min(d, sg(q, vec2(0.15, 0.55), vec2(1.45, 1.55))); d = min(d, sg(q, vec2(0.42, 0.55), vec2(1.60, 1.35))); for (int i = 0; i < 3; i++) { float x = -0.75 + 0.36 * float(i); float s = q.x - x - 0.12 * sin(q.y * 4.5 + floor(t * 2.0) * 1.57); d2 = min(d2, max(abs(s), max(0.72 - q.y, q.y - 1.65 + 0.2 * float(i)))); } }
	else if (kind == 2) { float a = atan(p.y, p.x), l = length(p); d = abs(l - 1.15 - 0.28 * abs(sin(a * 4.0))); d2 = min(abs(length(vec2(p.x, abs(p.y) + 0.55)) - 0.98), 9.0); d2 = max(d2, abs(p.x) - 0.85); d2 = min(d2, abs(length(p - 0.10 * vec2(sin(floor(t) * 2.0), 0.0)) - 0.24)); }
	else { d = 9.0; vec2 k0 = vec2(0.35, 1.8); for (int i = 0; i < 5; i++) { float f = float(i + 1); vec2 k1 = vec2((i % 2 == 0 ? -0.75 : 0.75) * (1.0 - 0.10 * f), 1.8 - 0.72 * f); d = min(d, sg(p, k0, k1)); k0 = k1; } d2 = abs(length(p * vec2(0.8, 0.52)) - 0.98); }
	float bz = 0.86 + 0.14 * step(0.35, vnoise(vec2(clock * 7.0, float(kind) * 9.0))), o1 = bz * step(0.05, vnoise(vec2(clock * 0.9, float(kind) * 5.0 + 2.0)) - 0.10), o2 = (0.55 + 0.45 * step(fract(t * 0.5 + float(kind) * 0.3), 0.7)) * bz;
	if (blast < 2.5) { o1 *= step(0.6, fract(blast * 7.0)) * step(0.4, blast); o2 *= step(1.4, blast); }
	vec3 a = kind == 0 ? vec3(1.0, 0.42, 0.10) : (kind == 1 ? vec3(1.0, 0.72, 0.22) : (kind == 2 ? vec3(1.0, 0.16, 0.42) : vec3(1.0, 0.60, 0.16))), b = kind == 0 ? vec3(1.0, 0.86, 0.60) : (kind == 1 ? vec3(1.0, 0.25, 0.12) : (kind == 2 ? vec3(1.0, 0.70, 0.30) : vec3(0.95, 0.14, 0.20)));
	a = mix(a, vec3(1.0, 0.10, 0.05), drive * 0.8); b = mix(b, vec3(1.0, 0.30, 0.16), drive * 0.8);
	vec3 c = a * o1 * (smoothstep(0.075, 0.035, d) * 1.3 + exp(-d * 5.0) * 0.38) + b * o2 * (smoothstep(0.065, 0.03, d2) * 1.2 + exp(-d2 * 6.0) * 0.30) + vec3(0.8, 0.7, 0.6) * (smoothstep(0.03, 0.01, d) * o1 + smoothstep(0.025, 0.01, d2) * o2) * 0.5;
	c *= smoothstep(2.0, 1.7, max(abs(p.x), abs(p.y))) * (0.85 + 0.35 * power + 0.3 * beat * drive);
	ALBEDO = c;
}
