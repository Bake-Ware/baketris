shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	vec2 o = vec2(1.35) / vec2(1280.0, 800.0);
	vec3 m = textureLod(TEXTURE, uv, 0.0).rgb;
	vec3 l = textureLod(TEXTURE, uv - vec2(o.x, 0.0), 0.0).rgb, r = textureLod(TEXTURE, uv + vec2(o.x, 0.0), 0.0).rgb;
	vec3 t = textureLod(TEXTURE, uv - vec2(0.0, o.y), 0.0).rgb, b = textureLod(TEXTURE, uv + vec2(0.0, o.y), 0.0).rgb;
	float e = length(l - r) + length(t - b);
	// flat inks, and the dots of the third one
	vec3 a = (m + l + r + t + b) * 0.2;
	float v = max(a.r, max(a.g, a.b)) + 0.001;
	vec3 hue = a / v;
	float st = floor(v * 4.0 + 0.5) / 4.0;
	float w = in_play(uv, 0.01);
	vec2 g = mat2(vec2(0.891, 0.454), vec2(-0.454, 0.891)) * px / 6.0;
	float d = length(fract(g) - 0.5);
	float tone = clamp((0.80 - v) * 0.75, 0.0, 0.62);
	float dots = smoothstep(0.02, -0.02, d - tone) * (1.0 - w * 0.75);
	c = mix(hue * mix(v, st, 0.6), hue * st * 0.60, dots);
	vec3 paper = vec3(1.0, 0.965, 0.87) * (0.97 + 0.03 * pn(px * 0.35));
	c = c * paper * 1.03;
	c = mix(c, vec3(0.03, 0.02, 0.04), smoothstep(0.42, 0.85, e) * 0.92);
	COLOR = vec4(world(c, UV), 1.0);
}
