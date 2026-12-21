shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	vec2 sz = vec2(4.0) / vec2(1280.0, 800.0);
	vec2 id = floor(uv / sz);
	vec2 at = (id + 0.5) * sz;
	// each line shifted on its own when it is hot, as a raster trick, off the well
	float off = smoothstep(0.19, 0.30, abs(uv.x - 0.5));
	at.x += floor(sin(id.y * 0.22 + clock * 4.0) * 2.4 * smoothstep(1.5, 3.0, heat) * off) * sz.x;
	c = cell(TEXTURE, at, sz);
	c = floor(c * 31.0 + 0.5) / 31.0;                    // five bits a channel
	c *= 0.94 + 0.06 * step(0.25, fract(px.y / 4.0));
	COLOR = vec4(world(c, UV), 1.0);
}
