shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// cranes (kind 0) that cross, each on its own way and in its own time, and beat their wings now and then; boats (kind 1) on the lake.
// COLOR.r: how far out on a wing; COLOR.g: whose back of the paper. custom: where, how fast, how high it swings, which paper; w over 1: only comes in OVERDRIVE
uniform int kind = 0;
uniform float flock = 0.0;
uniform float gone = 0.0;         // a gust that carries them on (it only adds up)
varying vec3 vc;
varying flat vec3 tint;
varying float bk_;
varying vec3 lp;
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	bk_ = COLOR.g;
	float t = clock * 0.45 + heat_t * 0.28;
	if (kind == 0) {
		float beat_ = clock * 3.0 + heat_t * 1.6 + c.x * 40.0;
		float glide = smoothstep(-0.2, 0.6, sin(beat_ * 0.21 + c.x * 9.0));
		float a = (0.42 + 0.62 * sin(beat_) * glide) * COLOR.r;
		float s = sign(v.z);
		v = vec3(v.x, v.y + abs(v.z) * sin(a), v.z * cos(a));
		n = normalize(vec3(n.x, n.y * cos(a) + 0.3 * sin(a), n.z - s * sin(a)));
		float wide = 64.0;
		float x = mod(c.x * wide + (t * (0.9 + 1.2 * c.y) + gone) * 1.6, wide) - wide * 0.5;
		float big = c.w > 1.0 ? flock : 1.0;
		vec3 q = vec3(v.x, v.y, v.z);
		float ya = -0.55 + 0.25 * sin(t * 0.7 + c.x * 20.0);
		q = vec3(q.x * cos(ya) + q.z * sin(ya), q.y, q.z * cos(ya) - q.x * sin(ya));
		VERTEX = q * big;
		VERTEX += (vec3(x, 1.1 * sin(t * 0.8 + c.x * 30.0) * c.z, 0.0)) / length(MODEL_MATRIX[0].xyz);
	} else {
		float a = 0.07 * sin(t * 2.0 + c.x * 9.0);
		VERTEX = vec3(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a) + 0.08 * sin(t * 1.7 + c.x * 5.0), v.z);
		VERTEX.x += 1.2 * sin(t * 0.25 + c.x * 6.0) / length(MODEL_MATRIX[0].xyz);
	}
	float h = fract(c.w * 5.0);
	tint = h < 0.36 ? vec3(0.88, 0.84, 0.75) : (h < 0.58 ? vec3(0.66, 0.085, 0.07) : (h < 0.78 ? vec3(0.07, 0.20, 0.36) : vec3(0.72, 0.48, 0.14)));
	vc = normalize((MODEL_NORMAL_MATRIX * n));
	lp = VERTEX;
}
void fragment() {
	vec3 n = normalize(vc);
	if (!FRONT_FACING) n = -n;
	float lam = dot(n, normalize(vec3(-0.45, 0.72, 0.53)));
	vec3 c = mix(tint, vec3(0.88, 0.84, 0.75), bk_ * 0.85);
	c *= 0.50 + 0.62 * smoothstep(-0.5, 0.9, lam);
	ALBEDO = shown(c);
}
