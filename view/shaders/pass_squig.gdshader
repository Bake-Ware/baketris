shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// a set in the corner of a lounge: colours beside their lines, dots crawling, two fields
	float w = in_play(uv, 0.02);
	float fld = mod(floor(clock * 30.0), 2.0);
	vec2 u = uv;
	u.x += sin(uv.y * 40.0 + clock * 5.0) * 0.0006 * (1.0 + heat) * (1.0 - w);
	vec2 o = vec2(1.0 / 1280.0, 0.0);
	vec3 m = textureLod(TEXTURE, u, 0.0).rgb;
	vec3 l = textureLod(TEXTURE, u - o * 3.0, 0.0).rgb, r = textureLod(TEXTURE, u + o * 3.0, 0.0).rgb;
	vec3 cs = (l + r + textureLod(TEXTURE, u - o * 6.0, 0.0).rgb) / 3.0;
	float y = lum(m);
	c = y + (cs - lum(cs)) * 1.12;
	float e = abs(lum(l) - lum(r));
	float crawl = mod(floor(px.x * 0.5) + floor(px.y * 0.5) + floor(clock * 20.0), 2.0) - 0.5;
	c += crawl * e * 0.35 * (1.0 - 0.6 * w);
	c += max(lum(m) - lum(l), 0.0) * 0.18;                    // and the ringing to the right of an edge
	c *= 0.965 + 0.035 * step(0.5, fract(px.y * 0.5 + fld * 0.5));
	c = mix(c, vec3(0.5), 0.02);
	COLOR = vec4(world(c, UV), 1.0);
}
