shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// the air bends: everything round the well breathes, and is drawn up and in
	float w = in_play(uv, 0.04);
	vec2 d = (uv - vec2(0.818, 0.31)) * vec2(1.6, 1.0);
	float r = length(d);
	float T = clock * 0.5 + heat_t * 0.3;
	float sw = 0.055 * sin(r * 7.0 - T * 2.0) * smoothstep(0.1, 0.8, r) * (0.6 + 0.4 * heat * 0.5);
	float pull = 0.018 * sin(T * 1.3) + 0.012 * heat * beat;
	vec2 e = mat2(vec2(cos(sw), sin(sw)), vec2(-sin(sw), cos(sw))) * d * (1.0 + pull);
	vec2 u = mix(vec2(0.818, 0.31) + e / vec2(1.6, 1.0), uv, w);
	c = textureLod(TEXTURE, u, 0.0).rgb;
	vec3 s = textureLod(TEXTURE, u + vec2(0.004, 0.002), 0.0).rgb;
	c = mix(c, vec3(c.r, s.g, s.b), 0.35 * (1.0 - w));
	c = mix(vec3(lum(c)), c, 1.0 + 0.34 * (1.0 - w));
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.45);
	c *= 1.0 - 0.25 * smoothstep(0.55, 1.05, r) * (1.0 - w);
	COLOR = vec4(world(c, UV), 1.0);
}
