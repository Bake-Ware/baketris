shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
// The streets as a toy: sharp round the middle, soft at its edges. Four lines and every light turns green: the whole jam lets go at once and draws its lamps
// across the picture, white and red, round the well.
uniform float rush = 0.0;               // 1..0 since a blast
uniform float drive = 0.0;
void fragment() {
	vec2 uv = UV;
	float w = in_play(uv, 0.02);
	vec3 c = textureLod(TEXTURE, uv, 0.0).rgb;
	if (w < 1.0) {
		float off = smoothstep(0.18, 0.55, abs(uv.y - 0.5));
		vec3 s = vec3(0.0), hi = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.7854 + 0.3;
			vec3 x = textureLod(TEXTURE, uv + vec2(cos(a) * 0.625, sin(a)) * (0.0012 + 0.0050 * off) * (i % 2 == 0 ? 1.0 : 0.55), 0.0).rgb;
			s += x;
			hi += max(textureLod(TEXTURE, uv + vec2(cos(a) * 0.625, sin(a)) * (i % 2 == 0 ? 0.011 : 0.005), 0.0).rgb - 0.66, 0.0);
		}
		vec3 q = mix(c, s / 8.0, 0.35 + 0.65 * off) + hi * (0.045 + 0.05 * drive);
		q = mix(vec3(lum(q)), q, 1.10);
		if (rush > 0.0) {
			float t = 1.0 - rush, k = smoothstep(0.0, 0.10, t) * smoothstep(1.0, 0.45, t);
			vec2 d = (uv - 0.5) * vec2(1.6, 1.0);
			float side_ = d.x > 0.0 ? 1.0 : -1.0;
			// lanes that bend round the well
			float x = abs(d.x) - 0.33 - 0.05 * sin(d.y * 5.0 + 0.6);
			float ln = x * 15.0, i = floor(ln), f = fract(ln) - 0.5;
			float up = i < 3.0 ? 1.0 : -1.0;
			float run = d.y * up * 1.3 + t * (3.4 + ph(vec2(i, side_)) * 1.6);
			float str = smoothstep(0.32, 0.75, pn(vec2(run * 2.3 + i * 9.0, i * 3.0 + side_ * 5.0)));
			float wire = smoothstep(0.42, 0.05, abs(abs(f) - 0.20)) * step(0.0, i) * step(i, 5.5);
			vec3 lc = up > 0.0 ? vec3(1.0, 0.86, 0.58) : vec3(1.0, 0.10, 0.05);
			q *= 1.0 - 0.45 * k;
			q += lc * wire * wire * str * k * 1.15;
			q += vec3(0.05, 0.95, 0.35) * exp(-abs(length(d) - t * 1.5) * 9.0) * 0.45 * smoothstep(0.9, 0.2, t);         // green goes through the streets
		}
		c = mix(q, c, w);
	}
	COLOR = vec4(world(c, UV), 1.0);
}
