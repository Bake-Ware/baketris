shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
#include "common.gdshaderinc"
uniform float at = 0.0;           // where the snail is along this strip
uniform float len = 21.0;
void fragment() {                 // where it has been, it shines
	float y = (1.0 - UV.y) * len, d = at - y;
	float k = smoothstep(0.0, 0.5, d) * exp(-max(d, 0.0) * 0.16);
	float x = abs(UV.x - 0.5) * 2.0;
	float m = smoothstep(1.0, 0.6, x + 0.3 * (vnoise(vec2(y * 3.0, 1.0)) - 0.5));
	float gl = smoothstep(0.55, 0.8, vnoise(vec2(x * 2.0, y * 5.0))) + 0.25;
	ALBEDO = mix(vec3(0.6, 0.9, 0.8), vec3(0.9, 0.7, 1.0), vnoise(vec2(y * 0.9, 7.0))) * k * m * gl * 0.28 * (0.7 + 0.3 * sin(y * 2.0 + clock));
}
