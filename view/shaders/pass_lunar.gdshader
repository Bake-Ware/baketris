shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// red silk and gold leaf: a sheen across the weave, flecks in the air, lamps gone round and soft
	float w = in_play(uv, 0.015);
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	vec3 s = vec3(0.0);
	for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854; s += max(textureLod(TEXTURE, uv + vec2(cos(a), sin(a)) * (i % 2 == 0 ? 8.0 : 16.0) * o, 0.0).rgb - 0.55, 0.0); }
	c += s * vec3(0.075, 0.045, 0.018) * (1.0 + 0.2 * heat) * (1.0 - 0.4 * w);
	float wv = sin(px.x * 1.5708) * sin(px.y * 1.5708);
	float sh_ = 0.5 + 0.5 * sin((uv.x * 1.6 - uv.y * 0.9) * 7.0 + pn(uv * 5.0) * 3.0 - clock * 0.5);
	c *= 1.0 + (0.030 * wv + 0.10 * (pow(sh_, 3.0) - 0.3)) * (1.0 - 0.85 * w);
	c = mix(c, c * vec3(1.10, 0.96, 0.86), 0.6 * (1.0 - 0.6 * w));
	for (int L = 0; L < 2; L++) {
		float sz = L == 0 ? 34.0 : 21.0;
		vec2 p = px / sz;
		p.y += (clock + heat_t * 0.6) * (0.5 + 0.4 * float(L)) * (L == 0 ? -1.0 : 1.0) * 0.6;
		p.x += sin(p.y * 0.7 + float(L) * 2.0 + clock * 0.3) * 0.6;
		vec2 id = floor(p), f = fract(p) - 0.5;
		float on = step(0.955 - 0.02 * heat, ph(id + float(L) * 23.0));
		float a = clock * (1.0 + 2.0 * ph(id)) + ph(id + 2.0) * 6.28;
		f = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * f;
		float fl = abs(cos(a * 1.7 + ph(id) * 5.0));
		float m = step(abs(f.x) + abs(f.y) * 1.4, 0.16) * on * step(0.1, fl);
		c = mix(c, mix(vec3(0.55, 0.28, 0.05), vec3(1.0, 0.92, 0.55), fl), m * (1.0 - w));
	}
	vec2 e = min(px, vec2(1280.0, 800.0) - px);
	float b = step(abs(max(min(e.x, 22.0), 0.0) - 12.0), 1.4) * step(22.0, e.y) * 0.0;
	float fr = step(abs(min(e.x, e.y) - 8.0), 1.2);
	vec2 cr = e - 8.0;
	float me = step(max(abs(mod(cr.x, 30.0) - 15.0), abs(mod(cr.y, 30.0) - 15.0)), 9.0) * step(min(cr.x, cr.y), 24.0) * 0.0;
	c = mix(c, vec3(0.95, 0.72, 0.28), (fr + b + me) * 0.7);
	COLOR = vec4(world(c, UV), 1.0);
}
