shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	vec2 sz = vec2(5.0) / vec2(1280.0, 800.0);
	vec2 at = (floor(uv / sz) + 0.5) * sz;
	c = cell(TEXTURE, at, sz);
	// sixty-odd colours and no more
	float m = max(c.r, max(c.g, c.b));
	c = mix(vec3(lum(c)), c, 1.18);
	c = clamp(c, 0.0, 1.0);
	c = floor(c * vec3(4.0, 5.0, 4.0) + 0.5) / vec3(4.0, 5.0, 4.0);
	c = mix(c, vec3(0.02, 0.015, 0.05), step(m, 0.035));
	COLOR = vec4(world(c, UV), 1.0);
}
