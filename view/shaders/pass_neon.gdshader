shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
uniform sampler2D hist : filter_linear;
void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// tubes: their light runs over and stays a moment in the eye
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	vec3 h = textureLod(hist, uv + (uv - 0.5) * 0.010, 0.0).rgb;
	vec3 s = vec3(0.0);
	for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854; s += max(textureLod(TEXTURE, uv + vec2(cos(a), sin(a)) * (i % 2 == 0 ? 9.0 : 20.0) / R, 0.0).rgb - 0.35, 0.0); }
	c += s * 0.085 * (1.0 + 0.25 * heat) * mix(1.0, 0.25, w);
	c = max(c, h * vec3(0.62, 0.45, 0.70) * (1.0 - w) * (0.7 + 0.1 * heat));
	vec2 d = (uv - 0.5) * vec2(1.6, 1.0);
	vec2 ab = d * 0.0022 * (1.0 + beat * heat * 0.5) * (1.0 - 0.7 * w);
	c.r = mix(c.r, textureLod(TEXTURE, uv + ab, 0.0).r, 0.6);
	c.b = mix(c.b, textureLod(TEXTURE, uv - ab, 0.0).b, 0.6);
	float ring_ = abs(length(d) - fract(clock * 0.35) * 1.3);
	c += vec3(0.5, 0.1, 0.5) * exp(-ring_ * 40.0) * 0.05 * heat * (1.0 - w);
	c *= 0.97 + 0.03 * sin(px.y * 2.1);
	COLOR = vec4(world(c, UV), 1.0);
}
