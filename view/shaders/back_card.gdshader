shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	// the cloth, under the lamp
	float nap = ihash(floor(q * 380.0)) * 0.5 + 0.5 * inoise(q * vec2(120.0, 60.0));
	float l = exp(-dot(q * vec2(0.75, 0.95) - vec2(0.0, 0.1), q * vec2(0.75, 0.95) - vec2(0.0, 0.1)) * 0.95);
	c = vec3(0.012, 0.115, 0.055) * (0.75 + 0.45 * nap) * (0.25 + 1.5 * l);
	float r = length(q * vec2(0.62, 1.0) - vec2(0.0, 0.0));
	float ln = smoothstep(0.008, 0.003, abs(r - 0.90)) + smoothstep(0.005, 0.002, abs(r - 0.925));
	c = mix(c, vec3(0.75, 0.62, 0.30) * (0.3 + l), ln * 0.6);
	float an = atan(q.y, q.x * 0.62);
	vec2 g = vec2(fract(an * 5.0) - 0.5, (r - 0.78) * 9.0);
	float d = abs(g.x) * 1.3 + abs(g.y) - 0.30;
	c = mix(c, c * 1.9 + vec3(0.02, 0.04, 0.02), smoothstep(0.04, 0.0, abs(d)) * 0.7);
	float smoke = ifbm(vec2(q.x * 1.2 + clock * 0.04, q.y * 1.6 - clock * 0.06) + ifbm(q * 2.0 - clock * 0.03));
	c += vec3(0.30, 0.26, 0.18) * smoothstep(0.45, 0.8, smoke) * 0.20 * (0.6 + l) * (1.0 + 0.3 * heat);
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
