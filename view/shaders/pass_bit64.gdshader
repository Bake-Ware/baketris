shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// half the lines, stretched, and a smear over the edges of things
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	vec3 m = textureLod(TEXTURE, uv, 0.0).rgb;
	vec3 s = textureLod(TEXTURE, uv + o * vec2(2.0, 0.6), 0.0).rgb + textureLod(TEXTURE, uv - o * vec2(2.0, 0.6), 0.0).rgb
		+ textureLod(TEXTURE, uv + o * vec2(-0.6, 2.0), 0.0).rgb + textureLod(TEXTURE, uv - o * vec2(-0.6, 2.0), 0.0).rgb;
	vec3 w = textureLod(TEXTURE, uv + o * vec2(5.0, 3.0), 0.0).rgb + textureLod(TEXTURE, uv + o * vec2(-5.0, 3.0), 0.0).rgb
		+ textureLod(TEXTURE, uv + o * vec2(5.0, -3.0), 0.0).rgb + textureLod(TEXTURE, uv + o * vec2(-5.0, -3.0), 0.0).rgb;
	float ins = in_play(uv, 0.02);                        // (over the well a smear of half that: it is read, not looked at)
	c = mix(m * 0.34 + s * 0.165, m * 0.74 + s * 0.065, ins);
	c += max(w * 0.25 - 0.55, 0.0) * 0.5;                // light runs over
	c = c * 0.97 + 0.012;
	c += bayer(px * 0.5) / 42.0;
	COLOR = vec4(world(c, UV), 1.0);
}
