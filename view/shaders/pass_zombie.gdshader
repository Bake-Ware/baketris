shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// it has got into the eye: veins in from the edges, the colour going
	float w = in_play(uv, 0.02);
	vec2 d = (uv - 0.5) * vec2(1.6, 1.0);
	float r = length(d * vec2(0.85, 1.15));
	float T = clock;
	float pulse = 0.5 + 0.5 * sin(T * 2.2 + heat_t);
	vec2 u = uv + vec2(sin(uv.y * 14.0 + T * 1.3), cos(uv.x * 12.0 + T)) * 0.0012 * (1.0 + heat) * (1.0 - w);
	c = textureLod(TEXTURE, u, 0.0).rgb;
	float l = lum(c);
	vec3 g = mix(vec3(0.01, 0.03, 0.02), vec3(0.82, 0.95, 0.60), l);
	c = mix(c, g, 0.36 * (1.0 - 0.75 * w));
	float an = atan(d.y, d.x);
	float reach = 0.70 - 0.05 * heat - 0.02 * pulse * (1.0 + heat);
	float ve = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		vec2 p = d * (3.0 + fi * 2.5) + fi * 7.0;
		p += (vec2(pn(p * 1.7), pn(p * 1.7 + 9.0)) - 0.5) * 1.4;
		float n = abs(pn(p) - 0.5);
		ve = max(ve, smoothstep(0.045 - 0.008 * fi, 0.0, n) * (1.0 - fi * 0.2));
	}
	float k = smoothstep(reach, reach + 0.30, r) * (1.0 - w);
	c = mix(c, vec3(0.32, 0.015, 0.03) * (0.7 + 0.5 * pulse), ve * k * 0.85);
	c = mix(c, vec3(0.05, 0.0, 0.01), smoothstep(reach + 0.10, 1.15, r) * 0.75 * (1.0 - w));
	c += (ph(px + floor(T * 24.0) * 9.0) - 0.5) * 0.045 * (1.0 - 0.6 * w);
	COLOR = vec4(world(c, UV), 1.0);
}
