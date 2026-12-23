shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_add, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "sub.gdshaderinc"
varying vec2 q;
void vertex() { q = VERTEX.xy * 2.0; }
void fragment() {                 // a port's pane: thick, wet at the bottom, a lamp in it
	float r = length(q);
	if (r > 1.0) discard;
	float a = atan(q.y, q.x);
	vec3 c = vec3(0.25, 0.75, 0.95) * pow(r, 8.0) * 0.12;
	c += vec3(0.8, 0.95, 1.0) * smoothstep(0.05, 0.0, abs(r - 0.86)) * smoothstep(0.5, 0.0, abs(a - 2.2)) * 0.45;
	c += vec3(1.0, 0.75, 0.4) * smoothstep(0.03, 0.0, abs(r - 0.78)) * smoothstep(0.25, 0.0, abs(a - 1.2)) * 0.45 * sb_power();
	c += vec3(0.5, 0.8, 0.9) * smoothstep(0.02, 0.0, abs(q.x * 0.7 - q.y * 0.7 + 0.35)) * 0.03 + vec3(0.5, 0.8, 0.9) * smoothstep(0.09, 0.0, abs(q.x * 0.7 - q.y * 0.7 + 0.15)) * 0.020;
	vec2 g = q * 9.0, id = floor(g);
	float h = hash21(id + 33.0);
	c += vec3(0.4, 0.75, 0.85) * smoothstep(0.16, 0.05, length(fract(g) - 0.5 - (h - 0.5) * 0.5)) * step(0.62, h) * smoothstep(-0.2, -0.9, q.y) * 0.20;
	ALBEDO = shown(c);
}
