shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// a low lamp over a table: a pool of it, the room brown round it, smoke in the beam
	float w = in_play(uv, 0.02);
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	vec2 d = (uv - vec2(0.5, 0.45)) * vec2(1.35, 1.0);
	float r = length(d);
	float pool = smoothstep(0.98, 0.25, r + 0.02 * sin(clock * 0.9) * (1.0 + heat));
	c *= mix(1.0, 0.42 + 0.72 * pool, 1.0 - 0.8 * w);
	c = mix(c, c * vec3(1.10, 0.97, 0.78), 0.65 * (1.0 - 0.6 * w));
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	vec3 s = vec3(0.0);
	for (int i = 0; i < 6; i++) { float a = float(i) * 1.0472; s += max(textureLod(TEXTURE, uv + vec2(cos(a), sin(a)) * 14.0 * o, 0.0).rgb - 0.6, 0.0); }
	c += s * vec3(0.06, 0.05, 0.03);
	float sm = pn(uv * vec2(3.0, 2.4) + vec2(clock * 0.05, -clock * 0.08)) * pn(uv * vec2(7.0, 5.0) - clock * 0.06);
	c += vec3(0.75, 0.66, 0.48) * sm * pool * 0.10 * (1.0 - 0.8 * w);
	// the rosette of four inks, if you look
	vec2 g1 = mat2(vec2(0.966, 0.259), vec2(-0.259, 0.966)) * px / 3.2;
	c *= 1.0 - 0.05 * smoothstep(0.35, 0.15, length(fract(g1) - 0.5)) * (1.0 - 0.5 * w);
	COLOR = vec4(world(c, UV), 1.0);
}
