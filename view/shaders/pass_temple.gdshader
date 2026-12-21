shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// sun down through leaves: shafts that move, pollen in them, green over everything else
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	vec2 s0 = vec2(0.18, -0.15);
	vec2 d = (uv - s0) * vec2(1.6, 1.0);
	float an = atan(d.x, d.y);
	float sh_ = pn(vec2(an * 11.0 + clock * 0.06, clock * 0.10)) * pn(vec2(an * 27.0 - clock * 0.09, 3.0));
	sh_ = smoothstep(0.10, 0.50, sh_) * exp(-length(d) * 0.55) * smoothstep(1.35, 0.5, abs(an - 0.5));
	vec3 tr = vec3(0.0);
	vec2 st = (s0 - uv) * 0.022;
	for (int i = 1; i <= 5; i++) tr += max(textureLod(TEXTURE, uv + st * float(i), 0.0).rgb - 0.45, 0.0);
	c = mix(c, c * vec3(0.80, 0.90, 0.72), 0.75 * (1.0 - w));
	c += vec3(1.0, 0.90, 0.52) * sh_ * (0.62 + 0.15 * heat) * (1.0 - 0.75 * w) * (0.35 + lum(c));
	c += tr * vec3(0.06, 0.055, 0.03) * (1.0 - w);
	for (int k = 0; k < 2; k++) { vec2 p = px / (k == 0 ? 34.0 : 20.0); p += vec2(sin(clock * 0.3 + p.y) * 0.6, -(clock + heat_t * 0.6) * 0.25); vec2 id = floor(p), f = fract(p) - 0.5; float on = step(0.90, ph(id + float(k) * 9.0)); c += vec3(1.0, 0.92, 0.55) * smoothstep(0.10, 0.0, length(f)) * on * (0.10 + 0.9 * sh_) * (0.5 + 0.5 * sin(clock * 2.0 + ph(id) * 40.0)) * (1.0 - w); }
	float leaf = pn(uv * vec2(5.0, 4.0)) * 0.6 + pn(uv * vec2(17.0, 12.0) + 0.02 * sin(clock)) * 0.4;
	vec2 e = min(uv, 1.0 - uv) * vec2(1.6, 1.0);
	c = mix(c, vec3(0.015, 0.04, 0.012), smoothstep(0.10, -0.06, min(e.x, uv.y) - leaf * 0.16) * 0.80 * (1.0 - w));
	COLOR = vec4(world(c, UV), 1.0);
}
