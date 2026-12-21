shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// half the dots, and two hundred and sixteen colours laid in a pattern
	vec2 sz = vec2(2.0) / vec2(1280.0, 800.0);
	vec2 id = floor(uv / sz);
	c = textureLod(TEXTURE, (id + 0.5) * sz, 0.0).rgb;
	float w = in_play(uv, 0.004);
	c += bayer(id) / 5.0 * mix(0.9, 0.55, w);
	c = floor(clamp(c, 0.0, 1.0) * 5.0 + 0.5) / 5.0;
	COLOR = vec4(world(c, UV), 1.0);
}
