shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
// the theme's drifting motes: each instance loops through a box on its own path, all on the GPU
uniform vec3 box = vec3(34.0, 26.0, 14.0);
uniform vec3 centre = vec3(0.0, 10.0, -6.0);
uniform vec3 drift = vec3(0.2, 0.4, 0.0);
uniform float sway = 0.6;
uniform float size = 0.07;
uniform vec3 col : source_color = vec3(1.0);
uniform vec3 col2 : source_color = vec3(1.0);
uniform float power = 1.0;
uniform bool square = false;
varying flat float sd;
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	sd = c.w;
	float spd = 1.0 + heat * 0.8;
	vec3 p = c.xyz * box + drift * TIME * spd * (0.5 + sd);
	p += vec3(sin(TIME * 0.7 + sd * 40.0), cos(TIME * 0.5 + sd * 70.0), sin(TIME * 0.6 + sd * 20.0)) * sway;
	p = mod(p, box) - box * 0.5 + centre;
	float on = step(sd, 0.45 + heat * 0.19);          // more of them the hotter it is
	vec3 r = INV_VIEW_MATRIX[0].xyz, u = INV_VIEW_MATRIX[1].xyz;
	float s = size * (0.5 + sd) * on;
	VERTEX = p + r * VERTEX.x * s + u * VERTEX.y * s;
}
void fragment() {
	float m = square ? 1.0 : pow(max(0.0, 1.0 - length(UV - 0.5) * 2.0), 1.5);
	ALBEDO = mix(col, col2, fract(sd * 7.0)) * power * m * (0.6 + 0.4 * sin(TIME * 2.0 + sd * 50.0)) * (1.0 + 0.25 * heat);
}
