shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// a tape played once too often
	float st = floor(clock * 30.0);
	float tr = fract(uv.y - clock * 0.11);
	float band = smoothstep(0.035, 0.0, abs(tr - 0.5) - 0.004);
	vec2 u = uv;
	float w = in_play(uv, 0.02);
	u.x += (ph(vec2(floor(px.y), st)) - 0.5) * 0.0016 * (1.0 - w) + band * (ph(vec2(floor(px.y * 0.5), st)) - 0.5) * 0.03 * (1.0 - 0.85 * w);
	u.x += (ph(vec2(floor(px.y / 6.0), st)) - 0.5) * 0.10 * step(0.90, ph(vec2(floor(px.y / 40.0), floor(clock * 9.0)))) * max(boom_uv.w * 0.6, mood.x * 0.35) * (1.0 - w);      // the tape is chewed
	vec2 o = vec2(1.0 / 1280.0, 0.0);
	vec3 m = textureLod(TEXTURE, u, 0.0).rgb;
	// sharp in the light, smeared to the right in the colour
	vec3 b = vec3(0.0);
	for (int i = 0; i < 5; i++) b += textureLod(TEXTURE, u - o * (float(i) * 2.6 - 1.5), 0.0).rgb;
	b *= 0.2;
	float y = lum(m);
	vec3 uvc = b - lum(b);
	c = y + uvc * 1.18;
	c.r += (textureLod(TEXTURE, u + o * 2.5, 0.0).r - m.r) * 0.4;
	vec3 gl = max(textureLod(TEXTURE, u + vec2(6.0, 4.0) / vec2(1280.0, 800.0), 0.0).rgb + textureLod(TEXTURE, u - vec2(6.0, 4.0) / vec2(1280.0, 800.0), 0.0).rgb - 1.2, 0.0);
	c += gl * 0.16;
	c += band * ph(px + st) * 0.20 * (1.0 - 0.7 * w);
	c += (ph(floor(px / vec2(3.0, 1.0)) + st * 7.0) - 0.5) * 0.035;
	c *= 0.95 + 0.05 * sin(px.y * 3.14159);
	if (px.y > 786.0) c += (ph(vec2(floor(px.x * 0.1 + st * 3.0), px.y + st)) - 0.5) * 0.5;       // the head switching
	COLOR = vec4(world(c, UV), 1.0);
}
