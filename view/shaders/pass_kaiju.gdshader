shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float st = floor(clock * 18.0);                           // an old reel: it weaves, it is scratched, its lamps flare sideways
	vec2 j = (vec2(ph(vec2(st, 1.0)), ph(vec2(st, 2.0))) - 0.5) * vec2(0.0012, 0.0016) * (1.0 + heat * 0.8);
	vec2 u = uv + j;
	c = textureLod(TEXTURE, u, 0.0).rgb;
	vec3 fl = vec3(0.0);
	for (int i = 1; i <= 6; i++) {
		float d = float(i) * 0.011;
		fl += max(textureLod(TEXTURE, u + vec2(d, 0.0), 0.0).rgb - 0.62, 0.0) + max(textureLod(TEXTURE, u - vec2(d, 0.0), 0.0).rgb - 0.62, 0.0);
	}
	float w = in_play(uv, 0.02);
	c += fl * vec3(0.06, 0.10, 0.16) * (1.0 - 0.6 * w);
	float l = lum(c);
	vec3 g = mix(vec3(0.02, 0.10, 0.13), vec3(1.06, 0.92, 0.74), smoothstep(0.0, 0.9, l));
	c = mix(c, l * 0.35 + c * g * 1.02, 0.55 * (1.0 - 0.7 * w));
	c += (ph(px + st * 31.0) - 0.5) * 0.06 * (1.0 - 0.6 * w);
	float sx = ph(vec2(st, 7.0));
	c += smoothstep(0.0012, 0.0, abs(uv.x - sx)) * 0.12 * step(0.5, ph(vec2(st, 8.0)));
	vec2 sp = vec2(ph(vec2(st, 3.0)), ph(vec2(st, 4.0)));
	c *= 1.0 - 0.6 * smoothstep(0.006, 0.003, length((uv - sp) * vec2(1.6, 1.0))) * step(0.7, ph(vec2(st, 5.0)));
	COLOR = vec4(world(c, UV), 1.0);
}
