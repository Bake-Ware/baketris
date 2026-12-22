shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	vec2 u = q * vec2(1.1, 4.2);
	float pl = floor(u.y);
	float g = ifbm(vec2(u.x * 1.3 + pl * 7.0, u.y * 7.0) + ifbm(vec2(u.x, u.y * 2.0)) * 2.0);
	c = mix(vec3(0.42, 0.22, 0.09), vec3(0.72, 0.45, 0.20), g) * (0.88 + 0.12 * ihash(vec2(pl, 3.0)));
	c *= 0.55 + 0.45 * smoothstep(0.0, 0.06, abs(fract(u.y) - 0.0)) * smoothstep(0.0, 0.06, 1.0 - fract(u.y));
	float sun = smoothstep(0.35, 0.0, abs(fract((q.x + q.y * 0.6) * 0.42 + 0.2) - 0.5) - 0.12);
	c *= 0.55 + 0.75 * sun;
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
