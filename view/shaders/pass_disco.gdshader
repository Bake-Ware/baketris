shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// the ball: spots of light over everything, stars on what is bright
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	vec3 s = vec3(0.0);
	if (w < 0.98) for (int i = 1; i <= 4; i++) { float q = float(i) * 5.0, f = 1.0 / float(i); s += (max(textureLod(TEXTURE, uv + vec2(q, q * 0.4) / R, 0.0).rgb - 0.85, 0.0) + max(textureLod(TEXTURE, uv - vec2(q, q * 0.4) / R, 0.0).rgb - 0.85, 0.0) + max(textureLod(TEXTURE, uv + vec2(-q * 0.4, q) / R, 0.0).rgb - 0.85, 0.0) + max(textureLod(TEXTURE, uv - vec2(-q * 0.4, q) / R, 0.0).rgb - 0.85, 0.0)) * f; }
	c += s * 0.42 * (1.0 + 0.3 * heat) * mix(1.0, 0.07, w);
	vec2 d = (uv - vec2(0.15, 0.16)) * vec2(1.6, 1.0);
	float r = length(d), an = atan(d.y, d.x) + (clock + heat_t * 0.6) * 0.22;
	float lr = log(r + 0.12) * 5.0;
	vec2 g = vec2(an * 3.82, lr);
	vec2 id = floor(g), f2 = fract(g) - 0.5;
	float sp = smoothstep(0.30, 0.20, max(abs(f2.x), abs(f2.y))) * step(0.45, ph(id)) * (0.4 + 0.6 * step(0.5, fract(ph(id + 3.0) + clock * 0.8)));
	vec3 lc = 0.5 + 0.5 * cos(6.2832 * (ph(id + 7.0) + clock * 0.05 + vec3(0.0, 0.33, 0.67)));
	c += (c + 0.10) * lc * sp * smoothstep(0.10, 0.5, r) * (0.55 + 0.15 * heat + 0.35 * beat * heat * 0.4) * (1.0 - 0.80 * w);
	for (int i = 0; i < 3; i++) { float fi = float(i); vec2 q = uv - vec2(0.2 + 0.3 * fi, -0.05); float a = 0.5 * sin((clock + heat_t * 0.4) * (0.6 + 0.2 * fi) + fi * 2.1); float al = abs(q.x * 1.6 * cos(a) - q.y * sin(a)), up = q.x * 1.6 * sin(a) + q.y * cos(a); c += (0.5 + 0.5 * cos(6.2832 * (fi * 0.33 + clock * 0.07 + vec3(0.0, 0.33, 0.67)))) * smoothstep(0.02 + 0.14 * up, 0.0, al) * step(0.0, up) * 0.10 * (1.0 - 0.8 * w); }
	COLOR = vec4(world(c, UV), 1.0);
}
