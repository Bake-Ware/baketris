shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_add, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "haunt.gdshaderinc"
uniform vec2 look = vec2(0.0);
varying vec2 p;
void vertex() { p = VERTEX.xy; }
void fragment() {                 // two lights in a helmet
	vec2 q = vec2(abs(p.x - look.x * 0.09) - 0.23, p.y - look.y * 0.03);
	float r = length(q * vec2(1.0, 1.35)), shut = step(fract(clock * 0.17), 0.03);
	vec3 h = mix(vec3(0.35, 0.95, 1.0), vec3(1.0, 0.18, 0.06), danger_);
	ALBEDO = shown(h * (smoothstep(0.09, 0.03, r) * 1.5 + exp(-r * 11.0) * 0.5 * smoothstep(0.27, 0.15, abs(p.y))) * (1.0 - shut));
}
