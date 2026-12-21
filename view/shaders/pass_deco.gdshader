shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// gilt and smoke: a soft lens, warm in the lights, a printed grain
	float w = in_play(uv, 0.015);
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	vec3 s = vec3(0.0);
	for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854 + 0.2; s += textureLod(TEXTURE, uv + vec2(cos(a), sin(a)) * (i % 2 == 0 ? 7.0 : 15.0) * o, 0.0).rgb; }
	s /= 8.0;
	c = mix(c, max(c, s), 0.5 * (1.0 - 0.6 * w));
	float l = lum(c);
	vec3 gold = mix(vec3(0.020, 0.012, 0.022), mix(vec3(0.62, 0.36, 0.12), vec3(1.0, 0.92, 0.70), smoothstep(0.35, 1.0, l)), smoothstep(0.0, 0.55, l));
	c = mix(c, gold, 0.45 * (1.0 - 0.92 * w));
	// a border, cut in steps, as on a ticket
	vec2 e = min(px, vec2(1280.0, 800.0) - px);
	float d = min(e.x, e.y);
	float corner = max(0.0, 46.0 - min(e.x, e.y * 1.0)) * 0.0;
	float ln = step(abs(d - 9.0), 1.0) + step(abs(d - 14.0), 0.6);
	vec2 c2 = vec2(max(e.x, 0.0), max(e.y, 0.0));
	float st = step(abs(max(min(c2.x, 60.0) / 60.0, 0.0) + max(min(c2.y, 60.0) / 60.0, 0.0) - 0.9), 0.02) * step(c2.x, 60.0) * step(c2.y, 60.0);
	c = mix(c, vec3(0.92, 0.70, 0.32) * (0.8 + 0.4 * sin((uv.x + uv.y) * 6.0 + clock)), min(ln + st, 1.0) * 0.8);
	c += (ph(px * 0.9 + floor(clock * 16.0)) - 0.5) * 0.028 * (1.0 - 0.6 * w);
	COLOR = vec4(world(c, UV), 1.0);
}
