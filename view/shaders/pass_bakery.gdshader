shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// warm from the oven: a soft glow, steam in curls, sugar catching the light
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	vec3 s = vec3(0.0);
	for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854; s += max(textureLod(TEXTURE, uv + vec2(cos(a), sin(a)) * (i % 2 == 0 ? 7.0 : 16.0) / R, 0.0).rgb - 0.50, 0.0); }
	c += s * vec3(0.075, 0.058, 0.035) * (1.0 - 0.4 * w);
	c = mix(c, c * vec3(1.06, 1.0, 0.92) + vec3(0.012, 0.005, 0.0), 0.7 * (1.0 - 0.5 * w));
	vec2 q = uv * vec2(6.0, 3.4);
	q.y += TIME * 0.35 * (1.0 + 0.4 * heat);
	q.x += 0.8 * sin(q.y * 1.3 + TIME * 0.3) + 0.4 * sin(q.y * 2.9);
	float stm = abs(pn(q) - pn(q + 3.7));
	stm = smoothstep(0.10, 0.0, stm) * smoothstep(0.15, 0.55, uv.y) * smoothstep(1.05, 0.65, uv.y) * smoothstep(0.10, 0.35, abs(uv.x - 0.5));
	c += vec3(1.0, 0.95, 0.86) * stm * 0.22 * (1.0 - w);
	vec2 g = floor(px / 5.0);
	float gl = step(0.994, ph(g)) * pow(0.5 + 0.5 * sin(TIME * (1.0 + 3.0 * ph(g + 3.0)) + ph(g + 7.0) * 40.0), 8.0);
	c += vec3(1.0, 0.97, 0.9) * gl * smoothstep(0.3, 0.7, lum(c)) * 0.65 * step(length(fract(px / 5.0) - 0.5), 0.30) * (1.0 + 0.4 * heat);
	float ov = exp(-length((uv - vec2(0.10, 0.80)) * vec2(1.6, 1.0)) * 2.6);
	c += vec3(0.55, 0.22, 0.04) * ov * (0.45 + 0.12 * heat + 0.15 * sin(TIME * 3.0)) * (1.0 - w);
	COLOR = vec4(world(c, UV), 1.0);
}
