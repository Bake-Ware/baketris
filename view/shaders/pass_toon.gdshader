shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	vec3 m = textureLod(TEXTURE, uv, 0.0).rgb;
	// paint put on flat: the colour most like its neighbours, and a line where they part
	vec3 a = textureLod(TEXTURE, uv + o * vec2(2.0, 2.0), 0.0).rgb, b = textureLod(TEXTURE, uv + o * vec2(-2.0, 2.0), 0.0).rgb;
	vec3 d = textureLod(TEXTURE, uv + o * vec2(2.0, -2.0), 0.0).rgb, e = textureLod(TEXTURE, uv + o * vec2(-2.0, -2.0), 0.0).rgb;
	float ed = length(a - e) + length(b - d);
	float w = in_play(uv, 0.01);
	c = mix((m + a + b + d + e) * 0.2, m, max(w, smoothstep(0.1, 0.5, ed)));
	float v = max(c.r, max(c.g, c.b)) + 0.001;
	c = mix(c, c / v * (floor(v * 6.0 + 0.5) / 6.0), 0.45 * (1.0 - w));
	c = mix(c, c * vec3(0.10, 0.09, 0.20), smoothstep(0.75, 1.35, ed) * (1.0 - w) * 0.85);
	c = mix(vec3(lum(c)), c, 1.12);
	COLOR = vec4(world(c, UV), 1.0);
}
