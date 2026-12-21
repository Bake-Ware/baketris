shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// seen in smoke over a bowl: it drifts and folds at the rim, and signs come up in it
	float w = in_play(uv, 0.02);
	vec2 d = (uv - 0.5) * vec2(1.6, 1.0);
	float r = length(d);
	float T = clock * 0.5 + heat_t * 0.3;
	float k = smoothstep(0.38, 0.95, r) * (1.0 - w);
	vec2 fl = vec2(pn(uv * vec2(5.0, 3.2) + vec2(0.0, T)), pn(uv * vec2(5.0, 3.2) + vec2(7.0, T * 0.9))) - 0.5;
	fl += (vec2(pn(uv * vec2(12.0, 8.0) - T), pn(uv * vec2(12.0, 8.0) + 9.0 + T)) - 0.5) * 0.4;
	float sw = k * 0.10 * sin(T * 0.8 + r * 5.0);
	vec2 e = mat2(vec2(cos(sw), sin(sw)), vec2(-sin(sw), cos(sw))) * d;
	vec2 u = mix(uv, e / vec2(1.6, 1.0) + 0.5, 1.0 - w) + fl * 0.022 * k;
	c = textureLod(TEXTURE, u, 0.0).rgb;
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	vec3 s = vec3(0.0);
	for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854; s += max(textureLod(TEXTURE, u + vec2(cos(a), sin(a)) * (i % 2 == 0 ? 7.0 : 15.0) * o, 0.0).rgb - 0.45, 0.0); }
	c += s * vec3(0.055, 0.035, 0.085) * (1.0 + 0.2 * heat);
	float sm = pn(uv * vec2(4.0, 3.0) + fl * 2.0 + vec2(T * 0.3, -T * 0.5)) * 0.6 + pn(uv * vec2(9.0, 7.0) - fl * 3.0) * 0.4;
	c = mix(c, vec3(0.10, 0.05, 0.17) + vec3(0.10, 0.20, 0.12) * sm, smoothstep(0.45, 0.85, sm) * k * 0.65);
	// signs, a few at a time, at the rim
	for (int i = 0; i < 5; i++) {
		float fi = float(i);
		float t = (clock + heat_t * 0.6) * 0.22 + fi * 0.2;
		float id = floor(t), f = fract(t);
		float a = ph(vec2(id, fi)) * 6.2832;
		vec2 p = vec2(cos(a) * 0.70, sin(a) * 0.42) ;
		if (abs(p.x) < 0.34) p.x = sign(p.x + 0.01) * 0.62;
		vec2 q = (d - p) / (0.045 + 0.02 * ph(vec2(id, fi + 2.0)));
		float rr = length(q), an = atan(q.y, q.x) + clock * 0.5;
		float g = min(abs(rr - 1.0), abs(rr - 0.78));
		float n = 3.0 + floor(ph(vec2(id, fi + 5.0)) * 4.0);
		float seg = 6.2832 / n;
		g = min(g, abs(rr * cos(mod(an, seg) - seg * 0.5) - 0.78 * cos(seg * 0.5)) + step(0.80, rr));
		c += mix(vec3(0.6, 0.3, 1.0), vec3(0.4, 1.0, 0.6), ph(vec2(id, fi + 9.0))) * smoothstep(0.07, 0.02, g) * sin(f * 3.1416) * 0.55 * (1.0 - w);
	}
	vec2 g2 = floor(px / 6.0);
	float gl = step(0.9962, ph(g2 + floor(clock * 0.7))) * sin(fract(clock * 0.7) * 3.1416);
	c += vec3(0.9, 0.75, 1.0) * gl * step(length(fract(px / 6.0) - 0.5), 0.3) * (1.0 - 0.7 * w) * (0.5 + 0.3 * heat);
	COLOR = vec4(world(c, UV), 1.0);
}
