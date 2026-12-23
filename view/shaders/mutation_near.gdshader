shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// the nearest towers and their pipes, painted on a sheet of their own, lit red from the road; the screens on them are on: a wave, a map of the city
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float blast = 99.0;
uniform float drive = 0.0;
uniform float power = 0.0;
// what is on a screen: q 0..1, y up
vec3 on_screen(vec2 q, int k) {
	vec3 g = drive > 0.5 ? vec3(1.0, 0.16, 0.08) : (k == 0 ? vec3(0.35, 1.0, 0.85) : vec3(1.0, 0.62, 0.22)); float px = fwidth(q.x) * 1.5; vec3 c = g * 0.045;
	if (k == 0) { float x = q.x * 9.0, y = 0.5 + 0.30 * sin(x * 1.7 - clock * 2.2 - heat_t * 0.8) * sin(x * 0.6 + clock * 0.4) * (0.35 + 0.5 * power + 0.25 * beat) + 0.10 * sin(x * 5.0 - clock * 3.1) * power; float dy = abs(q.y - y); c += g * (smoothstep(0.045 + px, 0.02, dy) * 1.3 + 0.25 * exp(-dy * 12.0)); c += g * 0.10 * step(0.90, max(fract(q.x * 6.0), fract(q.y * 4.0))); }
	else { vec2 s = q * vec2(6.0, 5.0), i = floor(s); float h = ihash(i + 2.0); vec2 f = abs(fract(s) - 0.5); c += g * (0.12 + 0.55 * step(h, 0.35 + 0.3 * power) * (0.6 + 0.4 * sin(clock * (1.0 + 2.0 * h) + h * 40.0))) * step(max(f.x, f.y), 0.40); c += g * 1.2 * smoothstep(0.05 + px, 0.02, abs(q.y - 0.30 - 0.45 * q.x)); vec2 b = q - vec2(fract(clock * 0.11 + heat_t * 0.02), 0.0); b.y = q.y - 0.30 - 0.45 * fract(clock * 0.11 + heat_t * 0.02); c += vec3(1.0) * smoothstep(0.07 + px, 0.03, length(b)); }
	return c * (0.85 + 0.25 * sin(q.y * 90.0 + clock * 3.0));
}
void fragment() {
	vec4 t = texture(sheet, UV);
	vec3 c = lin(t.rgb);
	float h = ihash(floor(UV * vec2(84.0, 52.0)));
	float warm = smoothstep(0.30, 0.6, c.r) * smoothstep(0.02, 0.2, c.r - c.b);
	float dark = blast < 5.0 ? smoothstep(0.2, 0.3, blast) * smoothstep(2.6, 2.2, blast - h * 1.4) : 0.0;
	c *= mix(1.0, (0.25 + 0.75 * step(0.14, fract(h * 13.0 + floor(clock * 0.13 + h * 5.0) * 0.41)) * (1.0 - 0.6 * step(h, 0.10) * step(0.5, vnoise(vec2(clock * 9.0, h * 90.0))))) * (1.0 - 0.85 * dark), warm);
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	float road = smoothstep(0.35, 1.0, UV.y) * (0.35 + 0.35 * heat * (0.5 + 0.5 * beat) + 0.6 * mood.x);
	c += vec3(0.75, 0.05, 0.03) * l * road;
	c = mix(c, c * vec3(1.4, 0.45, 0.35), drive * 0.55);
	float flash_ = blast < 1.6 ? pow(1.0 - blast / 1.6, 2.0) : 0.0;
	c += vec3(0.8, 0.95, 0.95) * l * (flash_ * 2.2) * smoothstep(0.5, 0.0, abs(UV.x - 0.80));
	float al = t.a;
	const vec4 W[4] = { vec4(0.1560, 0.4940, 0.2030, 0.5880), vec4(0.2425, 0.8520, 0.2865, 0.9120), vec4(0.2940, 0.8520, 0.3385, 0.9120), vec4(0.6795, 0.8930, 0.7430, 0.9700) };
	for (int k = 0; k < 4; k++) { vec2 q = (UV - W[k].xy) / (W[k].zw - W[k].xy); if (q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0) { float o = smoothstep(0.0, 0.03, min(min(q.x, 1.0 - q.x), min(q.y, 1.0 - q.y))); c = mix(c, on_screen(vec2(q.x, 1.0 - q.y), k == 0 || k == 2 ? 0 : 1) * (k == 0 ? 1.0 : 0.7), o); al = max(al, o); } }
	ALBEDO = shown(c);
	ALPHA = al;
}
