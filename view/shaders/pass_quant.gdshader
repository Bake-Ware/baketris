shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// it is in three places, and they interfere; now and then it is looked at
	float w = in_play(uv, 0.015);
	float T = TIME * (1.0 + 0.5 * heat);
	float look = smoothstep(0.0, 0.08, fract(T * 0.22)) * smoothstep(1.0, 0.55, fract(T * 0.22));
	look *= 1.0 - 0.5 * beat * smoothstep(1.0, 3.0, heat);
	vec2 a = vec2(cos(T * 0.7), sin(T * 0.9)) * 0.010 * look * (1.0 + 0.6 * heat) * (1.0 - w);
	vec3 m = textureLod(TEXTURE, uv, 0.0).rgb;
	vec3 s1 = textureLod(TEXTURE, uv + a, 0.0).rgb, s2 = textureLod(TEXTURE, uv - a * 1.3, 0.0).rgb, s3 = textureLod(TEXTURE, uv + a.yx * vec2(-1.0, 1.0) * 1.1, 0.0).rgb;
	float f1 = 0.5 + 0.5 * cos((uv.x * 1.6 + uv.y) * 150.0 + T * 2.0), f2 = 0.5 + 0.5 * cos((uv.x * 1.6 - uv.y) * 150.0 - T * 2.3);
	vec3 sup = m * 0.40 + s1 * vec3(0.10, 0.25, 0.45) * (0.4 + 1.2 * f1) + s2 * vec3(0.45, 0.12, 0.30) * (0.4 + 1.2 * f2) + s3 * vec3(0.15, 0.30, 0.15);
	c = mix(m, sup, look * 0.85 * (1.0 - w));
	// the flash of being found
	float fl = exp(-fract(T * 0.22) * 30.0) * (1.0 - w);
	c += vec3(0.5, 0.75, 1.0) * fl * 0.10 * (1.0 + heat);
	float d = length((uv - 0.5) * vec2(1.6, 1.0)) - fract(T * 0.22) * 3.0;
	c += vec3(0.4, 0.7, 1.0) * exp(-abs(d) * 50.0) * 0.18 * (1.0 - w);
	COLOR = vec4(world(c, UV), 1.0);
}
