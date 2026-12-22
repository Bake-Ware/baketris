shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float y = q.y + 0.1;
	c = mix(vec3(0.60, 0.16, 0.05), vec3(0.06, 0.02, 0.05), smoothstep(-0.35, 0.55, y));
	c = mix(c, vec3(0.012, 0.012, 0.03), smoothstep(0.3, 1.1, y));
	float sm = ifbm(vec2(q.x * 1.6, q.y * 1.3 - clock * 0.06) + ifbm(q * 2.0 + clock * 0.03) * 0.8);
	c = mix(c, vec3(0.03, 0.02, 0.025), smoothstep(0.42, 0.75, sm) * 0.85);
	c += vec3(0.9, 0.30, 0.06) * pow(max(0.0, 1.0 - abs(y + 0.30) * 1.6), 3.0) * (0.25 + 0.12 * heat) * (0.8 + 0.2 * inoise(vec2(q.x * 3.0, clock * 3.0)));
	for (int i = 0; i < 4; i++) {                            // searchlights
		float fi = float(i);
		vec2 o = vec2(-1.3 + fi * 0.87, -0.75);
		float an = 0.35 * sin((clock + heat_t * 0.5) * (0.35 + 0.1 * fi) + fi * 2.1) + (fi - 1.5) * 0.12;
		vec2 d = q - o;
		float al = d.x * cos(an) - d.y * sin(an);
		float up = d.x * sin(an) + d.y * cos(an);
		c += vec3(0.65, 0.80, 1.0) * smoothstep(0.02 + 0.10 * up, 0.0, abs(al)) * step(0.0, up) * exp(-up * 0.9) * 0.20;
	}
	float fl = step(0.96, ihash(vec2(floor(clock * 7.0), 2.0)));
	c += vec3(0.5, 0.7, 1.0) * fl * smoothstep(0.4, 1.0, sm) * 0.35 * heat * 0.5;
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
