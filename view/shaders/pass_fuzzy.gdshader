shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// every edge grows a little fur
	float w = in_play(uv, 0.015);
	vec2 cellp = px / vec2(2.5, 2.5);
	float an = (pn(px / 46.0) - 0.5) * 5.0 + 1.9 + sin(clock * 0.8 + px.x * 0.008) * 0.25 * (1.0 + heat * 0.5);
	float len = (ph(cellp) * 0.75 + 0.25 * ph(floor(px / 9.0))) * 11.0 * (1.0 - w);
	vec2 d = vec2(cos(an), sin(an)) * len / vec2(1280.0, 800.0);
	c = textureLod(TEXTURE, uv + d, 0.0).rgb;
	c = mix(c, textureLod(TEXTURE, uv + d * 0.45, 0.0).rgb, 0.35);
	float sh = len / 11.0;
	c *= 1.0 - 0.13 * (1.0 - sh) * (1.0 - w);
	c += 0.025 * (sh - 0.5) * (1.0 - w);
	c = mix(c, c * vec3(1.04, 1.0, 0.97), 0.6);
	COLOR = vec4(world(c, UV), 1.0);
}
