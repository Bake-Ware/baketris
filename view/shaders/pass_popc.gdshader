shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// warm and buttery: a soft glow off everything light, salt glinting, hot air off the popper
	float w = in_play(uv, 0.02);
	vec2 u = uv;
	u.x += (pn(vec2(uv.x * 26.0, uv.y * 40.0 - clock * 2.6)) - 0.5) * 0.004 * smoothstep(0.45, 1.0, uv.y) * (1.0 - w) * (0.5 + 0.6 * heat);
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	c = textureLod(TEXTURE, u, 0.0).rgb;
	vec3 s = vec3(0.0);
	for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854; s += textureLod(TEXTURE, u + vec2(cos(a), sin(a)) * (i % 2 == 0 ? 6.0 : 14.0) * o, 0.0).rgb; }
	s *= 0.125;
	c += max(s - 0.40, 0.0) * vec3(0.42, 0.30, 0.12) * (1.0 - 0.45 * w);
	c = mix(c, c * vec3(1.06, 0.98, 0.84), 0.7 * (1.0 - 0.5 * w));
	vec2 g = floor(px / 5.0);
	float gl = step(0.9955, ph(g)) * pow(0.5 + 0.5 * sin(clock * (1.5 + 3.0 * ph(g + 3.0)) + ph(g + 7.0) * 40.0), 10.0);
	c += vec3(1.0, 0.95, 0.8) * gl * smoothstep(0.25, 0.7, lum(c)) * 0.55 * step(length(fract(px / 5.0) - 0.5), 0.32);
	// light from the box at the back
	vec2 d = (uv - vec2(0.5, -0.12)) * vec2(1.6, 1.0);
	float an = atan(d.x, d.y);
	float bm = smoothstep(0.75, 0.2, abs(an)) * (0.6 + 0.4 * pn(vec2(an * 24.0, floor(clock * 18.0)))) * exp(-length(d) * 0.9);
	c += vec3(1.0, 0.9, 0.7) * bm * (0.045 + 0.02 * ph(vec2(floor(clock * 18.0), 2.0))) * (1.0 - 0.75 * w);
	COLOR = vec4(world(c, UV), 1.0);
}
