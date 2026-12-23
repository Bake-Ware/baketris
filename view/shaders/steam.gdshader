shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// steam (or smoke) that goes up from a place: a column that wavers, thins and leans
uniform vec3 col : source_color = vec3(0.9);
uniform float power = 0.5;
uniform float seed_ = 0.0;
uniform float rise = 0.35;
uniform float wide = 0.5;             // how wide at the top, of its quad
uniform float lean = 0.0;
void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	float T = clock * rise + heat_t * rise * 0.25;
	p.x -= lean * p.y * p.y + (vnoise(vec2(p.y * 2.2 - T * 1.6, seed_)) - 0.5) * 0.45 * p.y;
	float w = mix(0.16, wide, pow(p.y, 0.7)) * 0.5;
	float n = inoise(vec2(p.x * 5.0 + seed_, p.y * 3.4 - T * 4.0)) * 0.55 + inoise(vec2(p.x * 11.0 - seed_, p.y * 7.0 - T * 6.5)) * 0.45;
	float a = pow(max(1.0 - abs(p.x) / w, 0.0), 1.3) * smoothstep(0.32, 0.80, n + 0.12) * smoothstep(0.0, 0.22, p.y) * smoothstep(1.0, 0.30, p.y);
	ALBEDO = shown(lin(col) * (0.70 + 0.5 * n));
	ALPHA = clamp(a * power, 0.0, 1.0);
}
