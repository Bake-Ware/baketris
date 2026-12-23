shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
// Looked at as one looks at small things: sharp across the middle, soft above and below. Four lines, and the steam of all of them at once.
uniform float steam = 0.0;
uniform float drive = 0.0;
void fragment() {
	vec2 uv = UV;
	float w = in_play(uv, 0.02);
	float off = smoothstep(0.10, 0.52, abs(uv.y - 0.66)) * (1.0 - w);
	float r = off * 0.0065 + 0.0006;
	vec3 c = textureLod(TEXTURE, uv, 0.0).rgb * 0.30;
	vec3 hi = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854 + 0.4, k = i % 2 == 0 ? 1.0 : 0.55;
		vec3 s = textureLod(TEXTURE, uv + vec2(cos(a) * 0.625, sin(a)) * r * k, 0.0).rgb;
		c += s * 0.0875;
		hi += max(s - 0.70, 0.0);
	}
	c = mix(c, textureLod(TEXTURE, uv, 0.0).rgb, w);
	c += hi * 0.05 * vec3(1.0, 0.8, 0.5) * (1.0 - w);
	float l = lum(c);
	c = mix(c, mix(vec3(l), c, 1.14) * vec3(1.04, 1.0, 0.94), 1.0 - w);               // painted things: strong colours, a warm lamp
	if (drive > 0.01) {                                              // so fast that what is beside it runs into lines
		float y = uv.y * 46.0, n = ph(vec2(floor(y), 3.0));
		float x = uv.x * 1.6 + clock * (2.2 + 2.0 * n) * (n > 0.5 ? 1.0 : -1.0);
		float s = step(0.72, n) * smoothstep(0.5, 0.0, abs(fract(y) - 0.5)) * smoothstep(0.55, 0.95, pn(vec2(x * 3.0, floor(y))));
		c += vec3(1.0, 0.72, 0.35) * s * drive * 0.32 * (1.0 - w) * smoothstep(0.25, 0.75, abs(uv.x - 0.5) * 2.0);
	}
	if (steam > 0.0) {
		float t = 1.0 - steam;
		vec2 q = uv * vec2(1.6, 1.0);
		float n = pn(q * 4.0 + vec2(-t * 2.0, t * 3.0)) * 0.5 + pn(q * 9.0 + vec2(t * 3.0, t * 4.0)) * 0.3 + pn(q * 21.0 + t * 5.0) * 0.2;
		float e = abs(uv.x - 0.5) * 2.0;
		float k = smoothstep(0.30, 0.62, n + 0.42 * smoothstep(1.1, 0.2, t * 1.6) - 0.34 + 0.25 * (uv.y - 0.4)) * smoothstep(0.0, 0.12, t) * smoothstep(1.0, 0.45, t) * smoothstep(0.30, 0.62, e);
		c = mix(c, mix(vec3(0.55, 0.52, 0.52), vec3(0.98, 0.95, 0.90), n), k * 0.92 * (1.0 - w));
	}
	COLOR = vec4(world(c, UV), 1.0);
}
