shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// space itself shakes a little
	float w = in_play(uv, 0.03);
	vec2 d = (uv - 0.5) * vec2(1.6, 1.0);
	float r = length(d);
	float T = clock * 2.0 + heat_t;
	vec2 o = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		vec2 k = vec2(cos(fi * 1.7 + 0.4), sin(fi * 1.7 + 0.4)) * (22.0 + fi * 9.0);
		o += k / length(k) * sin(dot(uv * vec2(1.6, 1.0), k) + T * (0.7 + 0.3 * fi)) * 0.0016;
	}
	o *= (1.0 - w) * (0.6 + 0.6 * heat);
	vec2 rr = d / (r + 0.001) / vec2(1.6, 1.0) * 0.0022 * (1.0 - w) * (1.0 + heat * 0.7);
	c = vec3(textureLod(TEXTURE, uv + o + rr, 0.0).r, textureLod(TEXTURE, uv + o, 0.0).g, textureLod(TEXTURE, uv + o - rr, 0.0).b);
	vec3 b = max(textureLod(TEXTURE, uv + o + vec2(0.006, 0.0), 0.0).rgb + textureLod(TEXTURE, uv + o - vec2(0.006, 0.0), 0.0).rgb
		+ textureLod(TEXTURE, uv + o + vec2(0.0, 0.009), 0.0).rgb + textureLod(TEXTURE, uv + o - vec2(0.0, 0.009), 0.0).rgb - 1.0, 0.0);
	c += b * 0.14;
	float gr = min(abs(fract((uv.x + o.x * 12.0) * 40.0) - 0.5), abs(fract((uv.y + o.y * 12.0) * 25.0) - 0.5));
	c += vec3(0.5, 0.35, 0.8) * smoothstep(0.5, 0.46, 0.5 + gr) * 0.0 + vec3(0.45, 0.3, 0.8) * smoothstep(0.03, 0.0, gr) * 0.055 * (1.0 - w);
	COLOR = vec4(world(c, UV), 1.0);
}
