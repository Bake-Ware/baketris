shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	vec2 u = q * vec2(1.4, 5.0);                           // walnut, polished
	float g = ifbm(u * vec2(1.2, 2.2) + vec2(ifbm(u * 0.6) * 2.5, 0.0));
	float ring_ = 0.5 + 0.5 * sin((u.y + g * 3.0) * 9.0);
	c = mix(vec3(0.050, 0.020, 0.008), vec3(0.13, 0.055, 0.022), ring_ * 0.6 + g * 0.4);
	c *= 0.5 + 0.5 * smoothstep(1.8, 0.2, length(q * vec2(0.8, 1.0)));
	float gl = exp(-dot(q - vec2(0.0, -0.2), q - vec2(0.0, -0.2)) * 0.9);
	c += vec3(0.16, 0.045, 0.008) * gl * (0.5 + 0.35 * heat + 0.4 * beat * heat * 0.4);
	float pl = step(0.86, abs(q.y)) ;                      // brass rails
	c = mix(c, mix(vec3(0.30, 0.17, 0.05), vec3(0.62, 0.42, 0.16), 0.5 + 0.5 * sin(q.y * 70.0)), pl * smoothstep(0.98, 0.94, abs(q.y)));
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
