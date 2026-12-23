shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_add, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "haunt.gdshaderinc"
varying flat vec4 inst;
varying vec2 p;
void vertex() {
	inst = INSTANCE_CUSTOM;
	p = VERTEX.xy;
	float z = length(MODEL_MATRIX[0].xyz);
	VERTEX += hm_float(MODEL_MATRIX[3].xyz - vec3(0.0, inst.g, 0.05), inst.r) / z;
}
void fragment() {
	float l = hm_lit(inst.r), s = inst.r * 40.0;
	vec3 f = hm_fire(), c = vec3(0.0);
	if (l > 0.01) {
		float tall = (1.0 + 0.30 * danger_ + 0.18 * beat * heat * 0.5) * (0.90 + 0.10 * sin(clock * 11.0 + s));
		vec2 q = p - vec2(0.0, 0.0);
		q.x += (0.030 * sin(clock * 7.0 + s) + 0.018 * sin(clock * 13.0 + s * 1.7)) * smoothstep(-0.05, 0.35, q.y) * 1.6;
		float y = (q.y + 0.10) / (0.42 * tall);
		float w = 0.085 * sqrt(max(sin(3.1416 * pow(clamp(y, 0.0, 1.0), 0.62)), 0.0)) * (1.0 - 0.35 * y);
		float d = abs(q.x) - w;
		float in2 = step(0.0, y) * step(y, 1.0);
		float body = smoothstep(0.012, -0.030, d) * in2;
		c = mix(f, vec3(1.0, 0.92, 0.66), smoothstep(0.0, -0.055, d) * 0.9) * body * 1.5;
		c += vec3(0.05, 0.15, 0.6) * body * smoothstep(0.28, 0.0, y);
		float r = length(p - vec2(0.0, 0.08));
		c += f * (0.24 * exp(-r * r * 24.0) + 0.11 * exp(-r * 4.6)) * smoothstep(0.98, 0.45, r) * hm_flick(inst.r);
	}
	if (boom_ < 3.5 && l < 0.9) {                               // put out: smoke
		float t = boom_, y = p.y + 0.05;
		float w = 0.05 * sin(y * 9.0 - t * 5.0 + s) * y * 2.0;
		c += vec3(0.20, 0.26, 0.32) * smoothstep(0.05 + 0.08 * y, 0.0, abs(p.x - w)) * step(0.0, y) * smoothstep(1.0, 0.2, y) * smoothstep(0.1, 0.4, t) * smoothstep(2.6, 0.8, t) * 0.6;
	}
	ALBEDO = shown(c * l + c * (1.0 - l));
}
