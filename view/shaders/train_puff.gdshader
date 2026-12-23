shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p) + 0.35 * (vnoise(p * 3.0 + clock * 0.8) - 0.5);
	ALBEDO = shown(mix(vec3(0.42, 0.40, 0.40), vec3(0.95, 0.92, 0.86), smoothstep(0.8, -0.6, p.y)));
	ALPHA = smoothstep(0.92, 0.35, r) * 0.80;
}
