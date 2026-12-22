shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float y = q.y;
	c = mix(vec3(0.36, 0.03, 0.22), vec3(0.015, 0.05, 0.10), smoothstep(-0.5, 0.7, y));
	float cl = ifbm(vec2(q.x * 1.5 + clock * 0.02, y * 2.0));
	c *= 0.6 + 0.7 * cl;
	// something enormous projected on the cloud: a ring of marks, turning
	vec2 h = q - vec2(-0.05, 0.42);
	float r = length(h), an = atan(h.y, h.x) + (clock + heat_t) * 0.12;
	float mk = step(abs(r - 0.55), 0.035) * step(0.4, ihash(vec2(floor(an * 9.0), 2.0))) + step(abs(r - 0.66), 0.006) + step(abs(r - 0.44), 0.004);
	c += vec3(0.05, 0.6, 0.75) * mk * 0.30 * (0.7 + 0.3 * step(0.5, fract(q.y * 60.0 + clock)));
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
