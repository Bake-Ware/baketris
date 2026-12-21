shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// the lens of someone lying on the carpet: sharp in a band, and soft over and under it
	float d = smoothstep(0.16, 0.50, abs(uv.x - 0.5) * 0.9 + abs(uv.y - 0.55) * 0.35) * 5.0 * (1.0 - in_play(uv, 0.03));
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	if (d > 0.1) {
		vec3 s = vec3(0.0);
		float w = 0.0;
		for (int i = 0; i < 12; i++) {                       // a disc, bright places heavier
			float fi = float(i) + 0.5;
			float a = fi * 2.39996, r = sqrt(fi / 12.0) * d;
			vec3 t = textureLod(TEXTURE, uv + vec2(cos(a), sin(a)) * r * o, 0.0).rgb;
			float k = 1.0 + 2.5 * smoothstep(0.6, 1.0, lum(t));
			s += t * k;
			w += k;
		}
		c = s / w;
	}
	c = mix(vec3(lum(c)), c, 1.16);
	c = c * 1.03 - 0.01;
	COLOR = vec4(world(c, UV), 1.0);
}
