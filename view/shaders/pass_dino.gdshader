shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// low sun through hot air: shafts from where it is, and everything trembling lower down
	float w = in_play(uv, 0.02);
	vec2 u = uv;
	u.x += (pn(vec2(uv.x * 30.0, uv.y * 60.0 - clock * 3.0)) - 0.5) * 0.0045 * smoothstep(0.35, 0.9, uv.y) * (1.0 - w) * (0.6 + 0.5 * heat);
	c = textureLod(TEXTURE, u, 0.0).rgb;
	vec2 s = vec2(0.80, 0.18);
	vec2 d = (s - uv) * 0.10;
	float j = ph(px) * 0.9;
	float sh_ = 0.0;
	for (int i = 0; i < 8; i++) sh_ += max(lum(textureLod(TEXTURE, uv + d * (float(i) + j) * 0.62, 0.0).rgb) - 0.50, 0.0) * (1.0 - float(i) / 9.0);
	c += vec3(1.0, 0.62, 0.28) * sh_ * 0.12 * (1.0 - 0.75 * w) * (1.0 + 0.2 * heat);
	float du = pn(uv * vec2(8.0, 5.0) + clock * 0.2) * pn(uv * vec2(20.0, 14.0) - clock * 0.15);
	c += vec3(0.9, 0.55, 0.25) * du * 0.09 * (1.0 - w);
	c = mix(c, c * vec3(1.08, 0.97, 0.82), 0.7 * (1.0 - 0.6 * w));
	COLOR = vec4(world(c, UV), 1.0);
}
