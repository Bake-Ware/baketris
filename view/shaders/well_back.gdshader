shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, fog_disabled;
#include "common.gdshaderinc"
uniform vec4 base : source_color = vec4(0.01, 0.012, 0.02, 0.82);
uniform vec3 line : source_color = vec3(0.2, 0.25, 0.35);
uniform float line_w = 0.035;
uniform int style = 0;            // 0 grid lines, 1 dots at the corners, 2 columns only
varying vec3 wp;
void vertex() { wp = VERTEX; }
void fragment() {
	vec2 p = wp.xy + vec2(5.0, 0.0);
	vec2 g = abs(fract(p + 0.5) - 0.5);
	float l = 0.0;
	if (style == 0) l = max(smoothstep(line_w, 0.0, g.x), smoothstep(line_w, 0.0, g.y));
	if (style == 1) l = smoothstep(line_w * 2.4, line_w, max(g.x, g.y));
	if (style == 2) l = smoothstep(line_w, 0.0, g.x) + 0.35 * smoothstep(line_w, 0.0, g.y);
	float rise = smoothstep(14.0, 0.0, wp.y);
	vec3 c = base.rgb + line * l * (0.55 + 0.35 * heat * 0.5 + 0.35 * beat * heat * 0.4);
	c += mix(line, vec3(1.0, 0.25, 0.05), armed) * rise * (0.02 + 0.03 * heat + 0.05 * armed * (0.6 + 0.4 * sin(TIME * 9.0)));
	ALBEDO = c;
	ALPHA = base.a;
}
