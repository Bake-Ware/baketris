shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
uniform vec3 box = vec3(46.0, 30.0, 22.0);
uniform vec3 col : source_color = vec3(0.55, 0.68, 0.85);
varying flat float sd;
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	sd = c.w;
	vec3 p = c.xyz * box;
	p.y -= clock * (26.0 + 16.0 * sd) + heat_t * 8.0;
	p.x -= clock * 5.0 + heat_t * 3.0;
	p = mod(p, box) - box * 0.5 + vec3(0.0, 10.0, -6.0);
	vec3 r = INV_VIEW_MATRIX[0].xyz;
	vec3 d = normalize(vec3(0.20, 1.0, 0.0));
	VERTEX = p + r * VERTEX.x * 0.035 + d * VERTEX.y * (1.1 + sd + 0.4 * heat) * step(sd, 0.6 + 0.14 * heat);
}
void fragment() { ALBEDO = col * (1.0 - abs(UV.x - 0.5) * 2.0) * smoothstep(1.0, 0.2, UV.y) * 0.28; }
