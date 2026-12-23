shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_add, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "sub.gdshaderinc"
varying vec2 p;
void vertex() { p = VERTEX.xy; }
void fragment() {                 // the well is a sonar's field: rings, and the beam that goes round in it
	float r = length(p), px = fwidth(p.x) + fwidth(p.y);
	vec3 h = mix(vec3(0.08, 0.85, 0.45), vec3(1.0, 0.14, 0.05), smoothstep(0.35, 0.75, danger_));
	h = mix(h, sb_hue(r * 0.06 - clock * 0.25), drive_ * 0.6);
	float g = smoothstep(px, 0.0, abs(fract(r / 2.5 + 0.5) - 0.5) * 2.5 - 0.015) * 0.11;
	g += smoothstep(px, 0.0, min(abs(p.x), abs(p.y)) - 0.012) * 0.07;
	float gl = sb_glow(p);
	g += gl * 0.085 + smoothstep(0.006, 0.0, sb_ago(p)) * 0.22 * smoothstep(0.2, 1.0, r);
	g *= 1.0 + gl * 1.5;
	if (boom_ < 1.5) g += smoothstep(1.2, 0.0, abs(r - boom_ * 16.0)) * 0.25;
	ALBEDO = shown(h * g);
}
