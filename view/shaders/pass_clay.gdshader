shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float st = floor(clock * 12.0);                          // twelve pictures a second
	vec2 j = (vec2(ph(vec2(st, 1.0)), ph(vec2(st, 2.0))) - 0.5) * 0.0014 * (1.0 + heat * 0.5);
	c = textureLod(TEXTURE, uv + j, 0.0).rgb;
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	float d = smoothstep(0.30, 0.60, abs(uv.x - 0.5)) * 2.6 * (1.0 - in_play(uv, 0.02));   // a lens close up: soft to the sides
	if (d > 0.05) {
		vec3 s = textureLod(TEXTURE, uv + o * vec2(d, d), 0.0).rgb + textureLod(TEXTURE, uv + o * vec2(-d, d), 0.0).rgb
			+ textureLod(TEXTURE, uv + o * vec2(d, -d), 0.0).rgb + textureLod(TEXTURE, uv + o * vec2(-d, -d), 0.0).rgb;
		c = c * 0.3 + s * 0.175;
	}
	c *= 0.97 + 0.05 * ph(vec2(st, 5.0));                   // the lamps are not quite steady
	c *= vec3(1.05, 1.0, 0.92);
	c += (ph(px * 0.7 + st * 13.0) - 0.5) * 0.030;
	if (ph(vec2(floor(uv.x * 500.0), st)) > 0.9985) c *= 0.8;
	COLOR = vec4(world(c, UV), 1.0);
}
