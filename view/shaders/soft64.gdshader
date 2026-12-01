shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "common.gdshaderinc"
// smooth light at the corners and a tiny texture smeared over; everything goes into the sky far off
uniform vec3 top : source_color = vec3(0.3, 0.8, 0.3);
uniform vec3 low : source_color = vec3(0.1, 0.4, 0.2);
uniform vec3 fog_col : source_color = vec3(0.62, 0.82, 1.0);
uniform float tex = 0.6;
uniform float near_ = 34.0;
uniform float far_ = 90.0;
uniform float check = 0.0;
varying float lit;
varying float dep;
varying vec3 wp;
varying vec3 wn;
float t3(vec2 u) {
	vec2 i = floor(u), f = fract(u);
	float a = ihash(i), b = ihash(i + vec2(1.0, 0.0)), c = ihash(i + vec2(0.0, 1.0)), d = ihash(i + vec2(1.0));
	return f.x + f.y < 1.0 ? a + f.x * (b - a) + f.y * (c - a) : d + (1.0 - f.x) * (c - d) + (1.0 - f.y) * (b - d);
}
void vertex() {
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lit = 0.45 + 0.6 * clamp(dot(wn, normalize(vec3(-0.35, 0.85, 0.4))), 0.0, 1.0);
	dep = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() {
	vec3 an = abs(wn);
	vec2 u = an.y > 0.6 ? wp.xz : an.x > an.z ? wp.zy : wp.xy;
	float t = t3(u * tex) * 0.6 + t3(u * tex * 0.31 + 5.0) * 0.4;
	vec3 k = mix(low, top, clamp(wn.y * 0.6 + 0.35 + (t - 0.5) * 0.9, 0.0, 1.0));
	float ck = mod(floor(wp.x * 0.35) + floor(wp.z * 0.35 + wp.y * 0.35), 2.0);
	k = mix(k, k * 0.78, ck * check);
	k *= lit;
	ALBEDO = mix(k, fog_col, smoothstep(near_, far_, dep) * 0.9);
}
