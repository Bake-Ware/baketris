shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_add, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// Lines in space, as a vector screen draws them: each a strip that always faces us, from VERTEX to CUSTOM0.xyz; UV which end, which side; UV2 when it is drawn (0..1) and what it is
// (0 the body, 1 a detail, 2 the fire under the rocket). model 0 a rocket, 1 a whale that swims, 2 small solids that tumble
uniform int model = 0;
uniform float drawn = 1.0;             // how far the pen has come
uniform float blast = 99.0;
uniform float drive = 0.0;
uniform vec3 ink = vec3(0.10, 1.0, 0.36);
varying float side;
varying float lit;
varying float kindv;
vec3 at(vec3 v, float ord, float kd) {
	float t = clock * 1.3 + heat_t * 0.30;
	if (model == 0) {
		if (kd > 1.5) v.y = -6.6 + (v.y + 6.6) * (0.35 + 0.35 * heat + 1.2 * drive) * (0.75 + 0.35 * sin(clock * 23.0 + ord * 90.0));
		v.y += (0.25 * sin(clock * 0.7) + 0.9 * drive + 0.05 * drive * sin(clock * 31.0));
	} else if (model == 1) { float b = smoothstep(1.0, -5.0, v.x); v.y += 0.30 * sin(t * 0.6) + b * b * 1.5 * sin(t + v.x * 0.35); if (abs(v.z) > 1.7 && v.x > -2.0) v.y += (abs(v.z) - 1.6) * 0.55 * sin(t * 0.8 + 1.0); }
	if (blast < 3.0) { float e = (1.0 - exp(-blast * 5.0)) * smoothstep(3.0, 1.0, blast); vec3 d = vec3(ihash(vec2(ord * 977.0, 1.0)), ihash(vec2(ord * 977.0, 2.0)), ihash(vec2(ord * 977.0, 3.0))) - 0.5; v += d * 9.0 * e; }
	float a = clock * 0.35 + heat_t * 0.10 + (model == 1 ? 0.5 * sin(clock * 0.2) : 0.0); if (model == 1) a = 0.55 * sin(a * 0.8) + 3.14159;
	return vec3(v.x * cos(a) + v.z * sin(a), v.y, v.z * cos(a) - v.x * sin(a));
}
void vertex() {
	float ord = UV2.x; kindv = UV2.y;
	vec4 a = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(at(VERTEX, ord, kindv), 1.0), b = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(at(CUSTOM0.xyz, ord, kindv), 1.0);
	float asp = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, w = 0.0125;
	vec2 pa = a.xy / a.w * vec2(asp, 1.0), pb = b.xy / b.w * vec2(asp, 1.0), d = pb - pa; d = length(d) < 0.0001 ? vec2(1.0, 0.0) : normalize(d);
	vec4 o = UV.x < 0.5 ? a : b;
	o.xy += (vec2(-d.y, d.x) * UV.y + d * (UV.x < 0.5 ? -0.12 : 0.12)) * w / vec2(asp, 1.0) * o.w;
	POSITION = o;
	side = UV.y;
	float far_ = (MODEL_MATRIX * vec4(at(UV.x < 0.5 ? VERTEX : CUSTOM0.xyz, ord, kindv), 0.0)).z;
	lit = (0.62 + 0.13 * clamp(far_, -3.5, 3.5)) * step(ord, drawn) * (1.0 + 4.0 * smoothstep(0.03, 0.0, drawn - ord) * step(drawn, 0.999));
	if (kindv > 1.5) lit *= clamp(0.25 * heat + drive, 0.0, 1.3);
}
void fragment() {
	float d = abs(side), core = smoothstep(0.26, 0.12, d), ha = exp(-d * 4.5) * (1.0 - d);
	vec3 k = kindv > 1.5 ? vec3(1.0, 0.45, 0.08) : (kindv > 0.5 ? mix(ink, vec3(1.0), 0.25) : ink); k = mix(k, vec3(1.0, 0.42, 0.06), drive * 0.55 * step(kindv, 1.5));
	ALBEDO = k * (core * 0.95 + ha * 0.38) * max(lit, 0.0) * (0.85 + 0.15 * beat * heat);
}
