shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
uniform float drive = 0.0;
// Smoke in a dark room: every light has a halo and a streak in it, and when it all pays out, beams turn through it.
void fragment() {
	vec2 uv = UV;
	float asp = TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x;
	float w = in_play(uv, 0.015);
	vec3 c = textureLod(TEXTURE, uv, 0.0).rgb;
	if (w < 0.99) {
		vec3 fl = vec3(0.0);
		float j = ph(floor(uv / TEXTURE_PIXEL_SIZE));
		for (int i = 1; i <= 4; i++) {
			float d = (float(i) - j) * 0.0085;
			fl += max(textureLod(TEXTURE, uv + vec2(d, 0.0), 0.0).rgb - 0.66, 0.0) + max(textureLod(TEXTURE, uv - vec2(d, 0.0), 0.0).rgb - 0.66, 0.0);
		}
		c += fl * vec3(0.16, 0.10, 0.20) * (1.0 - w);
		vec2 p = (uv - vec2(0.5, 0.0)) * vec2(asp, 1.0);
		float sm = pn(vec2(p.x * 2.2 + clock * 0.05, p.y * 3.0 - clock * 0.03)) * 0.6 + pn(vec2(p.x * 5.0 - clock * 0.07, p.y * 6.0)) * 0.4;
		c += vec3(0.16, 0.04, 0.26) * sm * sm * (0.13 + 0.05 * heat) * (1.0 - w);
		if (drive > 0.01) {
			vec3 bm = vec3(0.0);
			for (int i = 0; i < 4; i++) {
				float fi = float(i), sd = i < 2 ? -1.0 : 1.0;
				vec2 s = p - vec2(sd * asp * (0.24 + 0.20 * mod(fi, 2.0)), -0.05);
				float a = sd * 0.30 + 0.45 * sin(clock * (0.9 + 0.23 * fi) + fi * 1.9);
				float an = atan(s.x, s.y) - a, l = length(s);
				bm += (0.5 + 0.5 * cos(6.2832 * (fi * 0.23 + clock * 0.15 + vec3(0.0, 0.33, 0.67)))) * smoothstep(0.075, 0.0, abs(an)) * (0.55 + 0.6 * sm) * smoothstep(1.3, 0.1, l);
			}
			c += bm * drive * 1.05 * (0.55 + 0.45 * beat) * (1.0 - w);
		}
	}
	COLOR = vec4(world(c, UV), 1.0);
}
