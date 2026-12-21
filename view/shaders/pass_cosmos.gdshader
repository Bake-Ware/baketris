shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// the stars have points
	vec2 u = uv;
	c = textureLod(TEXTURE, u, 0.0).rgb;
	vec3 s = vec3(0.0);
	for (int i = 1; i <= 4; i++) { float q = float(i) * 4.5, f = 1.0 / float(i); s += (max(textureLod(TEXTURE, u + vec2(q, 0.0) / R, 0.0).rgb - 0.72, 0.0) + max(textureLod(TEXTURE, u - vec2(q, 0.0) / R, 0.0).rgb - 0.72, 0.0) + max(textureLod(TEXTURE, u + vec2(0.0, q) / R, 0.0).rgb - 0.72, 0.0) + max(textureLod(TEXTURE, u - vec2(0.0, q) / R, 0.0).rgb - 0.72, 0.0)) * f; }
	c += s * vec3(0.6, 0.55, 0.8) * mix(1.0, 0.5, w);
	COLOR = vec4(world(c, UV), 1.0);
}
