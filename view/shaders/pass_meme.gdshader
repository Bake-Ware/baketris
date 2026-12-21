shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// saved, posted, saved again
	float w = in_play(uv, 0.01);
	vec2 R = vec2(1280.0, 800.0);
	vec2 b8 = floor(px / 8.0) * 8.0 + 4.0;
	vec2 b16 = floor(px / 16.0) * 16.0 + 8.0;
	vec3 m = textureLod(TEXTURE, uv, 0.0).rgb;
	vec3 av = 0.25 * (textureLod(TEXTURE, (b8 + vec2(-2.0, -2.0)) / R, 0.0).rgb + textureLod(TEXTURE, (b8 + vec2(2.0, -2.0)) / R, 0.0).rgb + textureLod(TEXTURE, (b8 + vec2(-2.0, 2.0)) / R, 0.0).rgb + textureLod(TEXTURE, (b8 + vec2(2.0, 2.0)) / R, 0.0).rgb);
	vec3 ch = 0.25 * (textureLod(TEXTURE, (b16 + vec2(-4.0, -4.0)) / R, 0.0).rgb + textureLod(TEXTURE, (b16 + vec2(4.0, -4.0)) / R, 0.0).rgb + textureLod(TEXTURE, (b16 + vec2(-4.0, 4.0)) / R, 0.0).rgb + textureLod(TEXTURE, (b16 + vec2(4.0, 4.0)) / R, 0.0).rgb);
	float q_ = (0.45 + 0.30 * heat) * (1.0 - 0.8 * w);
	float l = lum(m), la = lum(av);
	float dl = l - la;
	float st = 0.05 + 0.12 * q_;
	float lq = la + floor(dl / st + 0.5) * st;
	// the ringing round anything sharp
	vec2 f = mod(px, 8.0);
	float busy = clamp(abs(dl) * 2.0 + abs(lum(textureLod(TEXTURE, (b8 + vec2(3.0, 0.0)) / R, 0.0).rgb) - la) + abs(lum(textureLod(TEXTURE, (b8 - vec2(0.0, 3.0)) / R, 0.0).rgb) - la), 0.0, 1.0);
	float rg = cos(f.x * 0.785 * (1.0 + floor(ph(b8) * 3.0)) + 0.4) * cos(f.y * 0.785 * (1.0 + floor(ph(b8 + 5.0) * 3.0)) + 0.4);
	lq += rg * busy * 0.10 * q_;
	vec3 j = vec3(lq) + (ch - lum(ch)) * 1.05;
	c = mix(m, j, clamp(0.35 + q_, 0.0, 1.0) * (1.0 - 0.75 * w));
	// and fried, when it is hot
	float hot = smoothstep(1.2, 3.0, heat) * (1.0 - 0.75 * w);
	vec3 fr = (c - 0.5) * 1.7 + 0.52;
	fr = mix(vec3(lum(fr)), fr, 1.9) * vec3(1.12, 1.0, 0.80);
	fr += (ph(px + floor(clock * 12.0)) - 0.5) * 0.16;
	c = mix(c, fr, hot * (0.40 + 0.25 * beat));
	COLOR = vec4(world(c, UV), 1.0);
}
