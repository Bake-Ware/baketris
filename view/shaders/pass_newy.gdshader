shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
uniform sampler2D hist : filter_linear;
void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// the shutter left open
	float w = in_play(uv, 0.02);
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	vec3 h = textureLod(hist, uv, 0.0).rgb;
	vec3 tr = vec3(0.0);
	for (int i = 1; i <= 5; i++) { float d = float(i) * 5.0; tr = max(tr, textureLod(TEXTURE, uv - vec2(0.0, d) * o, 0.0).rgb * (1.0 - float(i) * 0.16)); }
	c = mix(max(c, max(h * 0.62, (tr - 0.30) * 0.75)), c, w);
	vec3 s = vec3(0.0);
	for (int i = 1; i <= 4; i++) {
		float d = float(i) * 5.0, k = 1.0 / float(i);
		s += (max(textureLod(TEXTURE, uv + o * vec2(d, 0.0), 0.0).rgb - 0.82, 0.0) + max(textureLod(TEXTURE, uv - o * vec2(d, 0.0), 0.0).rgb - 0.82, 0.0)
			+ max(textureLod(TEXTURE, uv + o * vec2(0.0, d), 0.0).rgb - 0.82, 0.0) + max(textureLod(TEXTURE, uv - o * vec2(0.0, d), 0.0).rgb - 0.82, 0.0)) * k;
	}
	c += s * (0.6 + 0.3 * heat) * mix(1.0, 0.5, w);
	// paper coming down
	for (int i = 0; i < 2; i++) {
		float sz = i == 0 ? 46.0 : 30.0;
		vec2 p = px / sz;
		p.y -= TIME * (1.6 + float(i)) * (1.0 + 0.5 * heat);
		p.x += sin(p.y * 0.8 + float(i) * 3.0) * 0.5;
		vec2 id = floor(p), f = fract(p) - 0.5;
		float on = step(0.955 - 0.03 * heat, ph(id + float(i) * 19.0));
		float a = TIME * (2.0 + 3.0 * ph(id)) + ph(id + 3.0) * 6.28;
		f = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * f;
		float m = step(abs(f.x), 0.16) * step(abs(f.y), 0.09 * abs(cos(a * 1.3)) + 0.015) * on;
		vec3 cc = 0.5 + 0.5 * cos(6.2832 * (ph(id + 8.0) + vec3(0.0, 0.33, 0.67)));
		c = mix(c, cc * (0.5 + 0.6 * abs(cos(a * 1.3))), m * (1.0 - w));
	}
	COLOR = vec4(world(c, UV), 1.0);
}
