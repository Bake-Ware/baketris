shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "laundry.gdshaderinc"
uniform int fling = 0;            // 1: what a blast throws out of the drums
varying flat vec4 inst;           // r a seed, g what it is, b another seed
varying vec2 p;
varying float fold;
void vertex() {
	inst = INSTANCE_CUSTOM;
	p = VERTEX.xy * 2.0;
	float hang = 0.5 - VERTEX.y, s = inst.r;
	if (fling == 0) {
		float t = clock * 1.3 + heat_t * 0.5 + s * 30.0;
		float bl = exp(-boom_ * 0.9) * sin(boom_ * 7.0 + s * 3.0) * 1.1 + gust.x * 0.18 * sin(clock * 20.0 + s * 9.0);
		VERTEX.z += hang * hang * (0.16 * sin(t * 0.7 + 1.0) + bl) + 0.05 * sin(VERTEX.x * 9.0 + t * 1.7 + hang * 4.0) * hang;
		VERTEX.x += hang * ((0.05 + 0.03 * heat + 0.12 * drive_) * sin(t) + bl * 0.6);
		VERTEX.y += 0.012 * beat * heat;
		fold = sin(p.x * 4.5 + s * 20.0 + hang * 2.0 + 0.6 * sin(t));
	} else {
		float t = max(boom_ - 0.10 - 0.20 * inst.b, 0.0), h2 = fract(s * 17.3), h3 = fract(s * 41.9);
		float a = s * 40.0 + t * (4.0 + 5.0 * h2) * exp(-t * 0.25), b = h3 * 9.0 + t * 5.0;
		VERTEX.z += 0.20 * sin(VERTEX.x * 6.0 + t * 15.0);
		VERTEX.y += 0.14 * sin(VERTEX.x * 5.0 + t * 12.0 + 1.0);
		mat3 m = mat3(vec3(cos(a), sin(a), 0.0), vec3(-sin(a) * cos(b), cos(a) * cos(b), sin(b)), vec3(sin(a) * sin(b), -cos(a) * sin(b), cos(b)));
		VERTEX = m * VERTEX * smoothstep(0.0, 0.10, t) * smoothstep(3.2, 2.6, boom_);
		float go = (1.0 - exp(-t * 2.4)) / 2.4;                                    // out fast, stopped by the air, then it sinks
		vec3 v = vec3((h2 - 0.42) * 9.0 * sign(MODEL_MATRIX[3].x), 14.0 + 12.0 * h3, 15.0 + 12.0 * h2);
		VERTEX += (v * go - vec3(0.0, 3.6 * t * t, 0.0)) / length(MODEL_MATRIX[0].xyz);
		fold = sin(p.x * 4.0 + t * 9.0 + s * 20.0);
	}
}
void fragment() {
	int k = int(inst.g * 4.0);
	float d = lc_cut(p * 1.02, k);
	if (d > 0.0) discard;
	vec3 c = lc_print(p, inst.r, k);
	c *= 0.56 + 0.26 * fold + 0.22 * (0.5 + 0.5 * p.y);
	c *= 1.0 - 0.45 * smoothstep(-0.07, 0.0, d);
	if (!FRONT_FACING) c *= 0.6;
	if (fling == 0) c = mix(c, c * lc_hue(clock * 0.12 + inst.r) * 1.5, drive_ * 0.35);
	ALBEDO = shown(c * (0.92 + 0.04 * beat * heat));
}
