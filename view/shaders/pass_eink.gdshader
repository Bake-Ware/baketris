shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
uniform sampler2D hist : filter_linear;
void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// grains, black and white and some between; what was there before not quite gone
	vec2 id = floor(px / 2.0);
	vec2 sz = vec2(2.0) / vec2(1280.0, 800.0);
	vec2 at = (id + 0.5) * sz;
	float v = lum(textureLod(TEXTURE, at, 0.0).rgb);
	float old = lum(textureLod(hist, at, 0.0).rgb);
	float w = in_play(uv, 0.004);
	float g = v + bayer(id) * mix(0.16, 0.10, w);
	g = floor(clamp(g, 0.0, 1.0) * 7.0 + 0.5) / 7.0;
	g = mix(g, g + (old - v) * 0.13, 1.0);
	float grain = (ph(id * 0.5) - 0.5) * 0.030 + (pn(px / 3.0) - 0.5) * 0.02;
	g = 0.10 + 0.76 * g + grain;
	c = vec3(g) * vec3(0.985, 0.995, 0.955);
	c *= 1.0 - 0.10 * dot(uv - 0.5, uv - 0.5);
	COLOR = vec4(world(c, UV), 1.0);
}
