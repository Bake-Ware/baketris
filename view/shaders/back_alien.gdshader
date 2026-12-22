shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float y = q.y + 0.18;
	float T = clock * 0.03 + heat_t * 0.03;
	c = mix(vec3(0.10, 0.36, 0.42), vec3(0.20, 0.06, 0.32), smoothstep(-0.05, 0.55, y));
	c = mix(c, vec3(0.02, 0.010, 0.07), smoothstep(0.45, 1.15, y));
	vec2 sc = floor(q * 110.0);
	c += step(0.994, ihash(sc)) * smoothstep(0.2, 0.7, y) * vec3(0.8, 0.9, 1.0) * 0.7;
	// a world with a ring, and a small moon
	vec2 g = q - vec2(-0.92, 0.40);
	float r = length(g);
	float band = ifbm(vec2(g.x * 0.8 + T, (g.y + g.x * 0.22) * 9.0));
	if (r < 0.46) {
		float lit = smoothstep(-0.35, 0.35, dot(g / 0.46, normalize(vec2(0.6, 0.5))));
		c = mix(vec3(0.95, 0.45, 0.35), vec3(0.98, 0.78, 0.52), band) * (0.08 + 0.62 * lit);
		c += vec3(0.5, 0.2, 0.6) * smoothstep(0.38, 0.46, r) * 0.4;
	}
	vec2 rg = vec2(g.x * cos(0.28) + g.y * sin(0.28), (-g.x * sin(0.28) + g.y * cos(0.28)) * 4.6);
	float rr = length(rg);
	if (rr > 0.58 && rr < 0.92 && (rg.y < 0.0 || r > 0.46)) c = mix(c, mix(vec3(0.95, 0.82, 0.66), vec3(0.55, 0.40, 0.50), inoise(vec2(rr * 60.0, 1.0))), 0.62 * (0.35 + 0.65 * inoise(vec2(rr * 34.0, 4.0))));
	vec2 m2 = q - vec2(1.18, 0.62);
	if (length(m2) < 0.10) c = mix(vec3(0.35, 0.85, 0.80), vec3(0.08, 0.25, 0.35), smoothstep(-0.06, 0.08, -m2.x + m2.y));
	// curtains of light
	float cu = ifbm(vec2(q.x * 2.0 + sin(q.y * 2.0 + clock * 0.3) * 0.3, clock * 0.06));
	c += vec3(0.10, 0.75, 0.55) * smoothstep(0.50, 0.75, cu) * smoothstep(0.05, 0.4, y) * smoothstep(0.95, 0.4, y) * (0.25 + 0.14 * heat + 0.15 * beat * heat * 0.4);
	for (int i = 0; i < 3; i++) {                               // spires, with lit veins
		float fi = float(i);
		float x = q.x * (4.2 - fi) + fi * 7.0;
		float id = floor(x), f = fract(x) - 0.5;
		float h = (0.08 + 0.42 * ihash(vec2(id, fi))) * (1.0 - fi * 0.15) * smoothstep(0.2, 0.7, abs(q.x) + 0.1 * fi);
		float yy = y + 0.10 + 0.14 * fi;
		float w = 0.40 * pow(clamp(1.0 - yy / max(h, 0.02), 0.0, 1.0), 0.55) * (0.8 + 0.3 * sin(yy * 40.0 + id));
		if (yy < 0.0 || (yy < h && abs(f) < w)) {
			c = mix(vec3(0.07, 0.10, 0.20), vec3(0.015, 0.015, 0.045), fi / 2.0);
			float ve = smoothstep(0.06, 0.0, abs(f - 0.10 * sin(yy * 22.0 + id * 3.0))) * step(0.0, yy);
			c += mix(vec3(0.2, 0.9, 0.8), vec3(1.0, 0.3, 0.8), ihash(vec2(id, 5.0))) * ve * (0.22 + 0.3 * pow(0.5 + 0.5 * sin(yy * 16.0 - (clock + heat_t) * 2.0), 4.0));
		}
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
