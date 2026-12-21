shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// noon: the air shakes over the sand, the lens has the sun in it, whites run over
	float w = in_play(uv, 0.02);
	vec2 u = uv;
	u.x += (pn(vec2(uv.x * 34.0, uv.y * 70.0 - clock * 4.0)) - 0.5) * 0.0042 * smoothstep(0.40, 0.95, uv.y) * (1.0 - w) * (0.7 + 0.5 * heat);
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	c = textureLod(TEXTURE, u, 0.0).rgb;
	vec3 s = vec3(0.0);
	for (int i = 0; i < 6; i++) { float a = float(i) * 1.0472; s += max(textureLod(TEXTURE, u + vec2(cos(a), sin(a)) * 13.0 * o, 0.0).rgb - 0.72, 0.0); }
	c += s * vec3(0.12, 0.11, 0.08) * (1.0 - 0.6 * w);
	vec2 sun = vec2(0.215, 0.205);
	vec2 ax = vec2(0.5) - sun;
	for (int i = 0; i < 6; i++) {
		float k = float(i) * 0.36 + 0.25;
		vec2 d = (uv - sun - ax * k * 1.6) * vec2(1.6, 1.0);
		float r = 0.018 + 0.030 * fract(float(i) * 0.37 + 0.2);
		float hx = max(abs(d.x) * 0.866 + abs(d.y) * 0.5, abs(d.y));
		vec3 cc = 0.5 + 0.5 * cos(6.2832 * (float(i) * 0.17 + vec3(0.0, 0.33, 0.67)));
		c += cc * (smoothstep(r, r * 0.85, hx) * 0.055 + smoothstep(0.004, 0.0, abs(hx - r)) * 0.06) * (1.0 - 0.8 * w) * (1.0 + 0.3 * heat);
	}
	c = mix(c, c * vec3(1.05, 1.01, 0.93), 0.7 * (1.0 - w));
	c = mix(vec3(lum(c)), c, 1.08);
	COLOR = vec4(world(c, UV), 1.0);
}
