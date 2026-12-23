shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
// Warm light, a little steam on the lens. Four lines: the knife. The whole room is cut in two from corner to corner, comes apart, and closes again.
uniform float cut = 0.0;             // how far through it is, 0 not on, 1..0
uniform float drive = 0.0;
uniform float side_ = 1.0;
void fragment() {
	vec2 uv = UV;
	float w = in_play(uv, 0.02);
	vec2 d = normalize(vec2(1.0, -0.62 * side_));
	vec2 nn = vec2(-d.y, d.x) * side_;
	float l = dot((uv - vec2(0.5, 0.52)) * vec2(1.6, 1.0), vec2(nn.x, nn.y));
	float along = dot((uv - 0.5) * vec2(1.6, 1.0), d);
	float open_ = 0.0;
	if (cut > 0.0) {
		float t = 1.0 - cut;
		open_ = smoothstep(0.06, 0.20, t) * smoothstep(1.0, 0.45, t);
		open_ *= open_;
		float s = l > 0.0 ? 1.0 : -1.0;
		uv -= (d * vec2(0.625, 1.0) * s * 0.075 + nn * vec2(0.625, 1.0) * s * 0.020) * open_ * (1.0 - w);
	}
	vec3 c = textureLod(TEXTURE, uv, 0.0).rgb;
	vec3 av = 0.25 * (textureLod(TEXTURE, uv + vec2(0.004, 0.006), 0.0).rgb + textureLod(TEXTURE, uv - vec2(0.004, 0.006), 0.0).rgb + textureLod(TEXTURE, uv + vec2(0.004, -0.006), 0.0).rgb + textureLod(TEXTURE, uv - vec2(0.004, -0.006), 0.0).rgb);
	c = mix(c, av, 0.35 * (1.0 - w));                                   // the room is a little out of focus: the counter is what one looks at
	c += max(av - 0.55, 0.0) * vec3(1.0, 0.55, 0.30) * 0.45 * (1.0 - w);
	c = mix(c, c * vec3(0.94, 0.94, 0.96), 0.7 * (1.0 - w));
	if (drive > 0.0) {                                                // the grill is up: heat comes in from both sides
		float e = abs(uv.x - 0.5) * 2.0;
		float f = pn(vec2(uv.x * 14.0, uv.y * 5.0 + clock * 2.6)) * 0.6 + pn(vec2(uv.x * 31.0, uv.y * 11.0 + clock * 4.4)) * 0.4;
		float fl = smoothstep(0.72, 1.12, e + 0.42 * f * smoothstep(0.0, 1.0, uv.y) - 0.10);
		c = 1.0 - (1.0 - c) * (1.0 - vec3(1.0, 0.36, 0.06) * fl * drive * (0.26 + 0.16 * beat) * (1.0 - w));
	}
	if (cut > 0.0) {
		float t = 1.0 - cut;
		float gap = open_ * 0.020;
		c = mix(c, vec3(0.02, 0.008, 0.006), smoothstep(gap, gap * 0.6, abs(l)) * step(0.0005, gap) * (1.0 - w));
		float tip = mix(-1.3, 1.3, smoothstep(0.0, 0.10, t));               // the edge goes through, light on it
		float blade = exp(-abs(l) * mix(130.0, 420.0, smoothstep(0.0, 0.3, t))) * smoothstep(tip + 0.02, tip - 0.10, along) * smoothstep(0.42, 0.05, t);
		c += vec3(1.0, 0.97, 0.90) * blade * mix(1.5, 0.55, w * smoothstep(0.08, 0.16, t));
	}
	COLOR = vec4(world(c, UV), 1.0);
}
