shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// the edit: on the beat it jumps, turns its colours over, prints itself twice
	float w = in_play(uv, 0.02);
	float hot = smoothstep(0.5, 3.0, heat);
	float k = beat * hot;
	float cut = floor(clock * 2.2);
	float a = ph(vec2(cut, 1.0)), b = ph(vec2(cut, 2.0));
	vec2 u = uv;
	vec2 z = (uv - 0.5) * (1.0 - 0.06 * k * step(0.4, a)) + 0.5;
	u = mix(z, uv, w);
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	vec3 m = textureLod(TEXTURE, u, 0.0).rgb;
	vec3 g = textureLod(TEXTURE, u + vec2(7.0 + 16.0 * k, 0.0) * o, 0.0).rgb, h = textureLod(TEXTURE, u - vec2(7.0 + 16.0 * k, 0.0) * o, 0.0).rgb;
	vec3 sp = vec3(m.r * 0.55 + g.r * 0.45, m.g, m.b * 0.55 + h.b * 0.45);
	c = mix(sp, m, w);
	float l = lum(c);
	// solarised, or in two inks, for a beat at a time
	vec3 so = abs(sin(c * 3.6 + a * 6.0));
	vec3 t1 = 0.5 + 0.5 * cos(6.2832 * (a + vec3(0.0, 0.33, 0.67)));
	vec3 two = mix(vec3(0.03, 0.02, 0.10), mix(t1, vec3(1.0), 0.25), smoothstep(0.25, 0.30, l + 0.18 * (ph(floor(px / 3.0)) - 0.5)));
	float on = step(0.55, b) * (0.30 + 0.5 * hot) * step(0.4, ph(vec2(cut, 5.0)));
	c = mix(c, b > 0.78 ? two : so, on * 0.55 * (1.0 - w));
	// a scrawl of light round the edge of the frame
	float st = floor(clock * 10.0);
	vec2 e = abs(uv - 0.5);
	float fr = max(e.x * 1.0, e.y * 1.0) - 0.472 + 0.012 * (pn(px / 60.0 + st * 3.0) - 0.5);
	c = mix(c, mix(vec3(1.0, 0.9, 0.2), vec3(1.0, 0.2, 0.6), pn(px / 200.0 + st)), smoothstep(0.004, 0.0, abs(fr)) * 0.9);
	c += (ph(px + st * 7.0) - 0.5) * 0.03;
	COLOR = vec4(world(c, UV), 1.0);
}
