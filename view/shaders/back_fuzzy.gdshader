shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float n = ifbm(q * 2.0 + vec2(clock * 0.02, 0.0));
	c = mix(vec3(0.95, 0.58, 0.62), vec3(0.36, 0.42, 0.82), clamp(q.y * 0.55 + 0.45 + (n - 0.5) * 0.4, 0.0, 1.0));
	float st = ihash(floor(vec2(q.x * 120.0 + ifbm(q * 4.0) * 14.0, q.y * 40.0)));
	c *= 0.92 + 0.12 * st;
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
