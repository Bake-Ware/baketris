shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// a bee: from flower to flower along the hedges, hanging still a while at each. A blast sends them off.
uniform float away = 0.0;              // 0 at work .. 1 gone
uniform vec4 half_ = vec4(8.2, 13.0, 9.5, 1.6);     // where they fly: about x, half high, middle, half across
varying float side;
vec3 spot(float n, float s) {
	float a = fract(sin(n * 12.9 + s * 78.2) * 4375.5), b = fract(sin(n * 39.3 + s * 11.1) * 9182.7);
	float lr = fract(s * 7.7) < 0.5 ? -1.0 : 1.0;
	return vec3(lr * half_.x + (a - 0.5) * 2.0 * half_.w, half_.z + (b - 0.5) * 2.0 * half_.y, -2.4 + 0.5 * a);
}
void vertex() {
	float s = INSTANCE_CUSTOM.x;
	float t = clock * (0.20 + 0.08 * s) + heat_t * 0.04 + s * 40.0, n = floor(t), f = smoothstep(0.55, 1.0, t - n);
	vec3 a = spot(n, s), b = spot(n + 1.0, s);
	vec3 p = mix(a, b, f) + vec3(sin(clock * 7.0 + s * 30.0), cos(clock * 9.0 + s * 50.0), 0.0) * 0.10;
	p.y += sin(f * 3.1416) * 1.4;
	p += normalize(vec3(p.x, 3.0, 2.0)) * away * away * 40.0;
	side = b.x + b.y * 0.2 > a.x + a.y * 0.2 ? 1.0 : -1.0;
	vec3 r = INV_VIEW_MATRIX[0].xyz, up = INV_VIEW_MATRIX[1].xyz;
	VERTEX = (r * VERTEX.x + up * VERTEX.y) * 0.62 + p;
}
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	q.y = -q.y;
	q.x *= side;
	vec2 b = (q - vec2(0.0, -0.15)) * vec2(1.0, 1.55);
	float body = length(b) - 0.42;
	float wing = min(length((q - vec2(-0.08, 0.34 + 0.06 * sin(clock * 60.0))) * mat2(vec2(1.0, 0.5), vec2(-0.5, 1.0)) * vec2(1.0, 2.1)) - 0.34, 9.0);
	if (body > 0.0 && wing > 0.0) discard;
	vec3 c = mix(vec3(1.0, 0.62, 0.08), vec3(0.05, 0.03, 0.03), step(0.0, sin(b.x * 17.0 + 0.6)));
	c = mix(c, vec3(0.05, 0.03, 0.03), step(0.27, b.x));
	c *= 0.7 + 0.5 * smoothstep(-0.3, 0.3, b.y);
	ALBEDO = body > 0.0 ? vec3(0.85, 0.90, 1.0) : c;
	ALPHA = body > 0.0 ? 0.35 : 1.0;
	ALBEDO = shown(ALBEDO);
}
