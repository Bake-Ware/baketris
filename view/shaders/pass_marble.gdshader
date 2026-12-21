shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// sun through glass: bright threads moving over everything, and colours parting toward the edge
	float w = in_play(uv, 0.02);
	vec2 d = uv - 0.5;
	float r2 = dot(d, d);
	vec2 o = d * r2 * 0.014 * (1.0 - w);
	c = vec3(textureLod(TEXTURE, uv + o, 0.0).r, textureLod(TEXTURE, uv, 0.0).g, textureLod(TEXTURE, uv - o, 0.0).b);
	vec2 p = uv * vec2(9.6, 6.0);
	float t = TIME * 0.35 * (1.0 + 0.5 * heat);
	float ca = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i + 1);
		p += vec2(sin(p.y * 1.7 + t * fi * 0.9), cos(p.x * 1.5 - t * fi)) * 0.45;
		ca += 0.06 / (abs(sin(p.x + p.y * 0.6 + fi)) + 0.05);
	}
	ca = pow(clamp(ca * 0.45, 0.0, 1.0), 2.2);
	c += c * ca * vec3(1.1, 0.95, 0.70) * (0.9 + 0.3 * heat) * (1.0 - 0.80 * w);
	vec3 bl = max(textureLod(TEXTURE, uv + vec2(0.006, 0.008), 0.0).rgb + textureLod(TEXTURE, uv - vec2(0.006, 0.008), 0.0).rgb - 1.5, 0.0);
	c += bl * 0.20;
	COLOR = vec4(world(c, UV), 1.0);
}
