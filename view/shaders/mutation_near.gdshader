shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// the nearest towers and their pipes, painted on a sheet of their own, lit red from the road and white from the dome
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float blast = 99.0;
uniform float drive = 0.0;
void fragment() {
	vec4 t = texture(sheet, UV);
	vec3 c = lin(t.rgb);
	float h = ihash(floor(UV * vec2(84.0, 52.0)));
	float warm = smoothstep(0.30, 0.6, c.r) * smoothstep(0.02, 0.2, c.r - c.b);
	float dark = blast < 5.0 ? smoothstep(0.2, 0.3, blast) * smoothstep(2.6, 2.2, blast - h * 1.4) : 0.0;
	c *= mix(1.0, (0.3 + 0.7 * step(0.10, fract(h * 13.0 + floor(clock * 0.13 + h * 5.0) * 0.41))) * (1.0 - 0.85 * dark), warm);
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	float road = smoothstep(0.35, 1.0, UV.y) * (0.35 + 0.35 * heat * (0.5 + 0.5 * beat) + 0.6 * mood.x);
	c += vec3(0.75, 0.05, 0.03) * l * road;
	float flash_ = blast < 1.6 ? pow(1.0 - blast / 1.6, 2.0) : 0.0;
	c += vec3(0.8, 0.95, 0.95) * l * (flash_ * 2.2 + 0.35 * drive) * smoothstep(0.5, 0.0, abs(UV.x - 0.80));
	ALBEDO = shown(c);
	ALPHA = t.a;
}
