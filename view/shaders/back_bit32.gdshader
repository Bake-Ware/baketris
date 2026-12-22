shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float b = floor((q.y + 1.0) * 24.0) / 24.0;
	c = mix(vec3(0.20, 0.13, 0.22), vec3(0.015, 0.03, 0.09), smoothstep(0.5, 1.9, b));
	vec2 s = q - vec2(-0.5, 0.35);
	float ro = clock * 0.05;
	vec2 u = vec2(atan(q.x, q.y + 1.9) * 3.0 + clock * 0.02, length(q + vec2(0.0, 1.9)));
	vec2 tx = floor(u * vec2(18.0, 14.0)) / vec2(18.0, 14.0);
	float cl = ifbm(tx * vec2(2.0, 5.0) + vec2(clock * 0.05, 0.0));
	c += vec3(0.26, 0.10, 0.14) * smoothstep(0.45, 0.8, cl) * (0.5 + 0.4 * heat) * smoothstep(1.2, 0.0, abs(q.y));
	float st = step(0.992, ihash(floor(q * 90.0)));
	c += st * 0.5 * step(0.2, q.y);
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
