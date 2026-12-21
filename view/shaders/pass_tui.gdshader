shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
uniform sampler2D font : filter_nearest;
void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	vec2 cs = vec2(12.0, 16.0);
	vec2 id = floor(px / cs);
	vec2 f = floor((px - id * cs) * 0.5);                // 6 by 8 dots
	vec2 sz = cs / vec2(1280.0, 800.0);
	vec3 a = cell(TEXTURE, (id + 0.5) * sz, sz);
	float v = max(a.r, max(a.g, a.b));
	int g = int(clamp(v * 10.5, 0.0, 9.0));
	float ink = f.x < 5.0 && f.y < 7.0 ? texelFetch(font, ivec2(g * 6 + int(f.x), int(f.y)), 0).r : 0.0;
	vec3 hue = a / (v + 0.001);
	hue = floor(hue * 2.0 + 0.5) / 2.0;                  // the sixteen colours
	vec3 tx = mix(vec3(0.012, 0.02, 0.018), hue * (0.45 + 0.6 * v), ink);
	tx += hue * v * 0.07;
	vec3 raw = texture(TEXTURE, uv).rgb;
	c = mix(tx, raw, in_play(uv, 0.004));
	c *= 0.93 + 0.07 * step(0.5, fract(px.y * 0.5));
	c += vec3(0.0, 0.012, 0.006);
	COLOR = vec4(world(c, UV), 1.0);
}
