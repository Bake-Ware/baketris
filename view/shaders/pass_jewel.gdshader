shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// a star on everything that glitters
	float w = in_play(uv, 0.01);
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	vec3 s = vec3(0.0);
	for (int i = 1; i <= 5; i++) {
		float d = float(i) * 5.0;
		float k = 1.0 / float(i);
		vec3 a = textureLod(TEXTURE, uv + o * vec2(d, 0.0), 0.0).rgb, b = textureLod(TEXTURE, uv - o * vec2(d, 0.0), 0.0).rgb;
		vec3 e = textureLod(TEXTURE, uv + o * vec2(0.0, d), 0.0).rgb, f = textureLod(TEXTURE, uv - o * vec2(0.0, d), 0.0).rgb;
		s += (max(a - 0.86, 0.0) + max(b - 0.86, 0.0) + max(e - 0.86, 0.0) + max(f - 0.86, 0.0)) * k * mix(vec3(1.0, 0.9, 0.8), vec3(0.8, 0.9, 1.2), float(i) / 5.0);
	}
	c += s * (1.1 + 0.5 * heat) * mix(1.0, 0.55, w);
	c = mix(vec3(lum(c)), c, 1.10);
	COLOR = vec4(world(c, UV), 1.0);
}
