shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// The snow and the glitter in the glass. custom: seeds. spin: how far it has been whirled round; storm: how much of it is in the air
uniform float spin = 0.0;
uniform float storm = 0.0;
varying flat vec4 cu;
varying flat float gold;
void vertex() {
	cu = INSTANCE_CUSTOM;
	gold = step(0.60, cu.w);
	float on_ = step(cu.x, 0.22 + 0.9 * storm + 0.05 * heat);
	float a = cu.y * 6.2832 + spin * (0.6 + 0.9 * cu.z) + clock * 0.03, r = 5.0 + 17.0 * sqrt(cu.z);
	float y = fract(cu.x * 7.31 - clock * (0.030 + 0.035 * cu.w) + 0.10 * sin(spin * 0.7 + cu.y * 20.0) + spin * 0.015) * 27.0 - 2.5;
	vec3 at = vec3(cos(a) * r + 0.5 * sin(clock * 0.8 + cu.x * 40.0), y, -7.0 + 5.2 * sin(a));
	float s = (0.09 + 0.12 * fract(cu.w * 13.0)) * on_ * (gold > 0.5 ? 0.85 : 1.0);
	float t = clock * (1.0 + cu.x) + cu.y * 30.0 + spin * 3.0;
	vec2 v = VERTEX.xy; v = vec2(v.x * cos(t) - v.y * sin(t), v.x * sin(t) + v.y * cos(t)); if (gold > 0.5) v.x *= abs(cos(t * 1.7)) + 0.12;
	VERTEX = at + vec3(v * s, 0.0);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p);
	float tw = pow(0.5 + 0.5 * sin(clock * 6.0 + cu.x * 200.0 + cu.y * 90.0), 10.0);
	vec3 k = cu.y < 0.4 ? vec3(1.0, 0.76, 0.30) : (cu.y < 0.7 ? vec3(0.55, 0.92, 1.0) : vec3(1.0, 0.55, 0.75));
	if (gold > 0.5) { ALBEDO = shown(k * (0.55 + 0.4 * abs(p.x + p.y)) + tw * 1.2); ALPHA = step(max(abs(p.x), abs(p.y)), 0.75) * (0.75 + 0.25 * tw); }
	else { ALBEDO = shown(vec3(0.95, 0.98, 1.0)); ALPHA = smoothstep(1.0, 0.45, r) * 0.88; }
}
