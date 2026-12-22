shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	c = mix(vec3(0.95, 0.90, 0.80), vec3(0.42, 0.66, 0.86), smoothstep(-0.5, 0.8, q.y));
	vec2 u = q * 7.0;                                       // a baseplate for a sky
	vec2 f = fract(u) - 0.5;
	float r = length(f);
	c *= 1.0 + 0.10 * smoothstep(0.30, 0.27, r) * (0.5 + f.y - f.x) - 0.08 * smoothstep(0.04, 0.0, abs(r - 0.29));
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
