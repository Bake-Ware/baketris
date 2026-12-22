shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
void fragment() {
	float n = fbm(vec2(UV.x * 3.0, UV.y * 6.0 - clock * 3.5));
	float m = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	float e = 1.0 - m;
	float ar = 1.0 - smoothstep(0.0, 0.16, abs(fract(UV.y * 5.0 - clock * 2.4 - abs(UV.x - 0.5) * 0.8) - 0.5));
	vec3 c = mix(vec3(1.0, 0.20, 0.03), vec3(1.0, 0.45, 0.08), n);
	ALBEDO = c * armed * (0.04 + 0.10 * n + 0.30 * e + ar * 0.12) * (0.75 + 0.25 * sin(clock * 12.0));
	ALBEDO = shown(ALBEDO);
}
