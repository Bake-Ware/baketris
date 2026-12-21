shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// under a moving surface: everything sways, and nets of light go over it
	vec2 u = uv + vec2(sin(uv.y * 13.0 + TIME * 1.1) + 0.5 * sin(uv.y * 29.0 - TIME * 1.7), cos(uv.x * 11.0 + TIME * 0.9)) * 0.0026 * (1.0 - w) * (1.0 + 0.4 * heat);
	vec2 d = (uv - 0.5) * 0.005 * (1.0 - w);
	c = vec3(textureLod(TEXTURE, u + d, 0.0).r, textureLod(TEXTURE, u, 0.0).g, textureLod(TEXTURE, u - d, 0.0).b);
	vec2 p = uv * vec2(9.6, 6.0) + vec2(0.0, uv.y * 2.0);
	float t = TIME * 0.5 * (1.0 + 0.4 * heat), ca = 0.0;
	for (int i = 0; i < 3; i++) { float fi = float(i + 1); p += vec2(sin(p.y * 1.5 + t * fi * 0.8), cos(p.x * 1.4 - t * fi)) * 0.5; ca += 0.05 / (abs(sin(p.x + p.y * 0.5 + fi)) + 0.05); }
	ca = pow(clamp(ca * 0.5, 0.0, 1.0), 2.0) * smoothstep(1.1, 0.0, uv.y);
	c += (c * 0.8 + vec3(0.02, 0.09, 0.09)) * ca * (1.0 - 0.85 * w) * (0.9 + 0.2 * heat);
	float an = uv.x * 1.6 + uv.y * 0.35;
	float shf = pow(pn(vec2(an * 6.0 + TIME * 0.12, 1.0)), 3.0) * smoothstep(0.9, 0.0, uv.y);
	c += vec3(0.10, 0.36, 0.34) * shf * (1.0 - 0.8 * w) * (0.8 + 0.2 * heat);
	for (int i = 0; i < 8; i++) { float fi = float(i); vec2 b = vec2(ph(vec2(fi, 1.0)) + 0.012 * sin(TIME + fi), fract(ph(vec2(fi, 2.0)) - TIME * (0.04 + 0.05 * ph(vec2(fi, 3.0))) * (1.0 + 0.4 * heat))); float r = 0.006 + 0.016 * ph(vec2(fi, 4.0)); float q = length((uv - b) * vec2(1.6, 1.0)); c += vec3(0.5, 0.9, 0.9) * (smoothstep(0.0022, 0.0, abs(q - r)) * 0.30 + smoothstep(r * 0.3, 0.0, length((uv - b) * vec2(1.6, 1.0) + vec2(r * 0.35, r * 0.35))) * 0.35) * (1.0 - w); }
	COLOR = vec4(world(c, UV), 1.0);
}
