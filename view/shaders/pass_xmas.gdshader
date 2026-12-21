shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// in from the cold: frost on the pane, every lamp a star
	float w = in_play(uv, 0.015);
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	vec2 e = min(uv, 1.0 - uv) * vec2(1.6, 1.0);
	float ed = min(e.x, e.y) - 0.05 * length(max(0.25 - e, 0.0));
	float fr = pn(uv * vec2(9.6, 6.0)) * 0.5 + pn(uv * vec2(28.0, 18.0)) * 0.3 + pn(uv * vec2(80.0, 50.0)) * 0.2;
	float frost = smoothstep(0.20 + 0.22 * mood.x + 0.05 * mood.y, -0.02 + 0.10 * mood.x, ed - (fr - 0.5) * 0.28) * (1.0 - w);
	vec2 rf = (vec2(pn(uv * vec2(60.0, 38.0)), pn(uv * vec2(60.0, 38.0) + 9.0)) - 0.5) * 0.020 * frost;
	c = textureLod(TEXTURE, uv + rf, 0.0).rgb;
	vec3 s = vec3(0.0);
	for (int i = 1; i <= 4; i++) {
		float d = float(i) * 4.5, k = 1.0 / float(i);
		s += (max(textureLod(TEXTURE, uv + o * vec2(d, d * 0.58), 0.0).rgb - 0.78, 0.0) + max(textureLod(TEXTURE, uv - o * vec2(d, d * 0.58), 0.0).rgb - 0.78, 0.0)
			+ max(textureLod(TEXTURE, uv + o * vec2(d, -d * 0.58), 0.0).rgb - 0.78, 0.0) + max(textureLod(TEXTURE, uv - o * vec2(d, -d * 0.58), 0.0).rgb - 0.78, 0.0)
			+ max(textureLod(TEXTURE, uv + o * vec2(0.0, d * 1.15), 0.0).rgb - 0.78, 0.0) + max(textureLod(TEXTURE, uv - o * vec2(0.0, d * 1.15), 0.0).rgb - 0.78, 0.0)) * k;
	}
	c += s * vec3(0.9, 0.8, 0.65) * (0.65 + 0.3 * heat) * mix(1.0, 0.45, w);
	// ferns of ice
	vec2 p = uv * vec2(16.0, 10.0);
	vec2 i2 = floor(p), f = fract(p) - 0.5;
	float an = atan(f.y, f.x) + ph(i2) * 6.28;
	float fern = smoothstep(0.10, 0.0, abs(fract(an * 0.955) - 0.5) * length(f)) + smoothstep(0.08, 0.0, abs(fract(length(f) * 6.0 - abs(fract(an * 0.955) - 0.5) * 2.0) - 0.5)) * 0.5;
	c = mix(c, vec3(0.80, 0.90, 1.0), frost * (0.34 + 0.30 * fern * fr * 2.0));
	COLOR = vec4(world(c, UV), 1.0);
}
