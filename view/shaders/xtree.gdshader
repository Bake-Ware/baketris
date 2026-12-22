shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// a tree, hung with lights that go round it
varying vec3 op;
varying vec3 wn;
void vertex() { op = VERTEX; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	float an = atan(op.z, op.x);
	float l = 0.35 + 0.5 * clamp(dot(normalize(wn), normalize(vec3(-0.4, 0.5, 0.7))), 0.0, 1.0);
	float nd = ihash(floor(vec2(an * 24.0, op.y * 26.0)));
	vec3 k = mix(vec3(0.010, 0.07, 0.035), vec3(0.05, 0.22, 0.09), nd) * l;
	k = mix(k, vec3(0.75, 0.85, 1.0) * l, smoothstep(0.55, 0.8, inoise(vec2(an * 4.0, op.y * 6.0))) * step(0.1, wn.y) * 0.7);
	vec2 g = vec2(an * 2.6 + op.y * 1.3, op.y * 4.0);
	vec2 i = floor(g), f = fract(g) - 0.5;
	float d = length(f * vec2(1.0, 1.0));
	vec3 lc = 0.5 + 0.5 * cos(6.2832 * (ihash(i) + vec3(0.0, 0.33, 0.67)));
	float on_ = 0.35 + 0.65 * step(0.5, fract(ihash(i + 3.0) + (clock * 0.8 + heat_t * 0.7)));
	k += lc * (smoothstep(0.16, 0.08, d) * 1.5 + exp(-d * 7.0) * 0.5) * on_ * (1.0 + 0.5 * beat * heat * 0.4);
	ALBEDO = k;
	ALBEDO = shown(ALBEDO);
}
