shader_type spatial;
render_mode cull_back, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// freight that got away and drifts about outside. INSTANCE_CUSTOM: rgb its colour, a a seed. go: a blast pushes them off
uniform float push = 0.0;
varying vec3 op;
varying vec3 on;
varying flat vec4 cu;
void vertex() {
	cu = INSTANCE_CUSTOM;
	op = VERTEX; on = NORMAL;
	float s = cu.a * 40.0;
	vec3 ax = normalize(vec3(sin(s), cos(s * 1.7), sin(s * 2.3) + 0.2));
	float a = (clock * 0.16 + heat_t * 0.10) * (0.5 + fract(s)) + push * 3.0 + s;
	float si = sin(a), c = cos(a), o = 1.0 - c;
	mat3 m = mat3(vec3(o * ax.x * ax.x + c, o * ax.x * ax.y + ax.z * si, o * ax.z * ax.x - ax.y * si), vec3(o * ax.x * ax.y - ax.z * si, o * ax.y * ax.y + c, o * ax.y * ax.z + ax.x * si), vec3(o * ax.z * ax.x + ax.y * si, o * ax.y * ax.z - ax.x * si, o * ax.z * ax.z + c));
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 drift = vec3(sin(clock * 0.11 + s), sin(clock * 0.14 + s * 2.0), 0.0) * 0.9;
	drift += vec3(at.x * 0.35, (at.y - 10.0) * 0.3 + 2.0 * fract(s * 3.0), 3.0) * push;
	float sc = length(MODEL_MATRIX[0].xyz);
	VERTEX = m * VERTEX + drift / sc;
	NORMAL = m * NORMAL;
}
void fragment() {
	vec2 p = face_xy(op, on);
	vec3 col = cu.rgb * cu.rgb;
	float in_ = 0.5 - max(abs(p.x), abs(p.y));
	vec3 c = col * (0.65 + 0.35 * step(0.5, fract(p.x * 5.0)));
	if (abs(p.y) < 0.07) c = vec3(0.6);
	c = mix(c, vec3(0.42, 0.44, 0.48), step(in_, 0.085));
	if (min(0.5 - abs(p.x), 0.5 - abs(p.y)) < 0.17 && max(0.5 - abs(p.x), 0.5 - abs(p.y)) < 0.17) c = vec3(0.05);
	vec3 e = vec3(0.0);
	if (length(p - vec2(0.27, 0.27)) < 0.05) e = vec3(1.0, 0.3, 0.1) * step(0.6, fract(clock * 0.8 + cu.a * 7.0)) * 1.4;
	ALBEDO = shown(c);
	EMISSION = shown(e + c * 0.06);
	ROUGHNESS = 0.6;
}
