shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// a rotor, too fast to see but for its glint
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p), a = atan(p.y, p.x);
	float b = pow(0.5 + 0.5 * cos(a * 2.0 - clock * 7.0), 7.0);
	float rim = smoothstep(0.90, 0.95, r) * smoothstep(1.0, 0.97, r);
	ALBEDO = shown(mix(vec3(0.07, 0.08, 0.10), vec3(0.95, 0.75, 0.15), rim));
	ALPHA = smoothstep(1.0, 0.98, r) * (0.10 + 0.50 * b + 0.05 * rim);
}
