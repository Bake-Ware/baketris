shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
// Evening haze. When the mountain goes up the air shakes over everything, and ash comes down.
uniform float erupt = 0.0;
uniform float bang = 0.0;
void fragment() {
	vec2 uv = UV;
	float w = in_play(uv, 0.02);
	float sh = (0.0006 + 0.0022 * erupt + 0.006 * bang) * (1.0 - w);
	vec2 u = uv + vec2(pn(vec2(uv.x * 30.0, uv.y * 42.0 + clock * 3.0)) - 0.5, pn(vec2(uv.x * 34.0 + 9.0, uv.y * 40.0 + clock * 3.4)) - 0.5) * sh * 2.0;
	vec3 c = textureLod(TEXTURE, u, 0.0).rgb;
	vec3 hi = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		float a = float(i) * 1.0472 + 0.3;
		hi += max(textureLod(TEXTURE, u + vec2(cos(a) * 0.625, sin(a)) * 0.013, 0.0).rgb - 0.62, 0.0);
	}
	c += hi * vec3(0.20, 0.12, 0.06) * (1.0 - 0.8 * w);
	c = mix(c, c * vec3(1.05, 0.98, 0.93) + vec3(0.012, 0.004, 0.012), 1.0 - w);
	if (erupt > 0.01) {                                              // embers and ash across the glass
		vec2 g = uv * vec2(34.0, 21.0) + vec2(clock * 1.1, -clock * 2.6);
		vec2 i = floor(g);
		float h = ph(i);
		vec2 e = fract(g) - 0.5 - 0.3 * vec2(sin(h * 40.0 + clock), cos(h * 60.0));
		float k = step(0.80, h) * smoothstep(0.10, 0.03, length(e * vec2(1.0, 1.0 + h)));
		c = mix(c, h > 0.92 ? vec3(1.0, 0.42, 0.10) : vec3(0.12, 0.10, 0.11), k * erupt * 0.75 * (1.0 - w));
	}
	COLOR = vec4(world(c, UV), 1.0);
}
