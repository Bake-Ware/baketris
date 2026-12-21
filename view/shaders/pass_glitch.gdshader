shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.01);
	float T = TIME * (1.0 + 0.4 * heat);
	float st = floor(T * 10.0);
	float hot = 0.25 + 0.25 * heat;
	// blocks of it from another place or another moment
	vec2 mb = floor(px / vec2(32.0, 16.0));
	float b1 = step(1.0 - 0.030 * hot, ph(mb + st * 3.0));
	vec2 big = floor(px / vec2(160.0, 40.0));
	float b2 = step(1.0 - 0.045 * hot, ph(big + floor(T * 3.0) * 7.0));
	vec2 o = (vec2(ph(mb + st), ph(mb + st + 9.0)) - 0.5) * vec2(0.10, 0.04) * b1 + (vec2(ph(big + floor(T * 3.0)), ph(big + 5.0)) - 0.5) * vec2(0.25, 0.03) * b2;
	float row = floor(px.y / 4.0);
	float tear = step(0.985, ph(vec2(floor(px.y / 24.0), floor(T * 4.0))));
	o.x += (ph(vec2(row, st)) - 0.5) * 0.03 * tear;
	o *= 1.0 - w;
	float sp = (0.0016 + 0.005 * b2 + 0.003 * beat * hot) * (1.0 - 0.75 * w);
	vec3 m = textureLod(TEXTURE, uv + o, 0.0).rgb;
	c = vec3(textureLod(TEXTURE, uv + o + vec2(sp, 0.0), 0.0).r, m.g, textureLod(TEXTURE, uv + o - vec2(sp, 0.0), 0.0).b);
	// the bright runs down where it was not stopped
	float cx = floor(px.x / 3.0);
	float run = step(0.90, ph(vec2(cx, floor(T * 1.3)))) * (1.0 - w);
	vec2 up = vec2(uv.x, floor(uv.y * 26.0) / 26.0);
	vec3 s = textureLod(TEXTURE, up, 0.0).rgb;
	c = mix(c, s, run * step(0.30, lum(s)) * smoothstep(0.0, 0.2, hot) * 0.75);
	c = mix(c, vec3(1.0) - c, b2 * step(0.75, ph(big + 31.0 + floor(T * 3.0))) * (1.0 - w) * 0.8);
	c *= 0.96 + 0.04 * step(0.5, fract(px.y * 0.25));
	COLOR = vec4(world(c, UV), 1.0);
}
