shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// thrown by three lamps not quite together, a line at a time
	float w = in_play(uv, 0.015);
	float T = TIME * (1.0 + 0.4 * heat);
	float row = floor(px.y / 2.0);
	float st = floor(T * 11.0);
	float band = floor(uv.y * 26.0);
	float slip = step(0.965 - 0.02 * heat, ph(vec2(band, st))) * (ph(vec2(band, st + 5.0)) - 0.5) * 0.05 * (1.0 - w);
	vec2 u = uv + vec2(slip, 0.0);
	float ab = (0.0011 + 0.0016 * beat * heat * 0.4 + abs(slip) * 0.15) * (1.0 - 0.7 * w);
	c = vec3(textureLod(TEXTURE, u + vec2(ab, 0.0), 0.0).r, textureLod(TEXTURE, u, 0.0).g, textureLod(TEXTURE, u - vec2(ab, 0.0), 0.0).b);
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	vec3 s = vec3(0.0);
	for (int i = 0; i < 6; i++) { float a = float(i) * 1.0472; s += max(textureLod(TEXTURE, u + vec2(cos(a), sin(a)) * 9.0 * o, 0.0).rgb - 0.30, 0.0); }
	c += s * vec3(0.05, 0.09, 0.10);
	float ln = 0.80 + 0.20 * step(0.5, fract(px.y * 0.25));
	c *= mix(ln, 0.93 + 0.07 * ln, w);
	float sw = pow(max(0.0, 1.0 - abs(fract(uv.y - T * 0.16) - 0.5) * 12.0), 2.0);
	c += vec3(0.06, 0.28, 0.32) * sw * (0.35 + lum(c)) * mix(1.0, 0.4, w);
	float l = lum(c);
	c = mix(c, mix(vec3(0.0, 0.02, 0.03), vec3(0.45, 1.0, 1.05), l) * (0.4 + l), 0.30 * (1.0 - 0.95 * w));
	float spk = step(0.9988, ph(vec2(px.x, row) + st * 7.0));
	c += vec3(0.5, 1.0, 1.0) * spk * 0.5 * (1.0 - 0.6 * w);
	COLOR = vec4(world(c, UV), 1.0);
}
