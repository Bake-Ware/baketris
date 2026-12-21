shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// down the tube of a microscope
	float w = in_play(uv, 0.02);
	vec2 d = (uv - 0.5) * vec2(1.6, 1.0);
	float r = length(d);
	float foc = (0.5 + 0.5 * sin(clock * 0.45)) * smoothstep(0.25, 0.75, r) * 2.8 * (1.0 - w);
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	vec2 ca = d * 0.0035 * smoothstep(0.3, 0.8, r) * (1.0 - w);
	vec3 m = vec3(textureLod(TEXTURE, uv + ca, 0.0).r, textureLod(TEXTURE, uv, 0.0).g, textureLod(TEXTURE, uv - ca, 0.0).b);
	vec3 s = textureLod(TEXTURE, uv + o * vec2(foc, foc), 0.0).rgb + textureLod(TEXTURE, uv + o * vec2(-foc, foc), 0.0).rgb
		+ textureLod(TEXTURE, uv + o * vec2(foc, -foc), 0.0).rgb + textureLod(TEXTURE, uv + o * vec2(-foc, -foc), 0.0).rgb;
	c = foc > 0.3 ? m * 0.3 + s * 0.175 : m;
	// the rim of the field, with its coloured edge
	float R = 0.885 + 0.003 * sin(clock * 2.0);
	float v = smoothstep(R + 0.02, R - 0.02, r);
	c *= mix(0.04, 1.0, v);
	c += vec3(0.15, 0.25, 0.5) * exp(-abs(r - R) * 60.0) * 0.5 * (1.0 - w);
	c *= 1.0 - 0.25 * smoothstep(0.45, 0.9, r) * (1.0 - w);
	// dust on the glass
	vec2 cd = floor(px / 90.0);
	vec2 dp = (cd + vec2(ph(cd), ph(cd + 9.0))) * 90.0;
	c *= 1.0 - 0.10 * smoothstep(5.0, 2.0, abs(length(px - dp) - 5.0)) * step(0.80, ph(cd + 3.0)) * (1.0 - w);
	COLOR = vec4(world(c, UV), 1.0);
}
