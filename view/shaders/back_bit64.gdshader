shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	c = mix(vec3(0.70, 0.88, 1.0), vec3(0.16, 0.42, 0.95), smoothstep(-0.2, 0.9, q.y));
	float T = (clock + heat_t) * 0.012;
	for (int i = 0; i < 2; i++) {                           // big soft clouds
		vec2 u = vec2(q.x * 1.1 + T * (1.0 + float(i)) + float(i) * 3.0, q.y * 2.0 - float(i) * 0.4);
		float n = ifbm(u * 2.2);
		float w = smoothstep(0.46, 0.66, n) * smoothstep(-0.15, 0.25, q.y);
		c = mix(c, mix(vec3(0.80, 0.86, 1.0), vec3(1.0), smoothstep(0.5, 0.75, n)), w * 0.9);
	}
	vec2 s = q - vec2(0.95, 0.72);
	c += vec3(1.0, 0.9, 0.6) * exp(-dot(s, s) * 9.0) * 0.8;
	float an = atan(s.y, s.x);                               // rays when it is hot
	c += vec3(1.0, 0.95, 0.7) * smoothstep(0.4, 1.0, sin(an * 12.0 + clock * 0.5)) * exp(-length(s) * 1.1) * 0.22 * heat * 0.6;
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
