shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	vec2 sz = vec2(3.2) / vec2(1280.0, 800.0);           // 400 by 250
	vec2 id = floor(uv / sz);
	c = cell(TEXTURE, (id + 0.5) * sz, sz);
	c += bayer(id) / 15.0;                               // the dither of five bits, coarse
	c = floor(clamp(c, 0.0, 1.0) * 15.0 + 0.5) / 15.0;
	c = mix(vec3(lum(c)), c, 0.92);
	COLOR = vec4(world(c, UV), 1.0);
}
