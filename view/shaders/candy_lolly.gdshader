shader_type spatial;
render_mode cull_disabled, fog_disabled, unshaded, shadows_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// Lollipops as big as wheels: a disc wound of two or three ropes of sugar. INSTANCE_CUSTOM: x its colours, y a seed.
uniform float run = 0.0;
uniform float shine = 0.0;
varying flat vec4 cu;
void vertex() {
	cu = INSTANCE_CUSTOM;
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float r = length(p);
	float px = fwidth(r);
	if (r > 0.99) discard;
	float a = atan(p.y, p.x) / 6.2832;
	float dir = fract(cu.y * 5.0) < 0.5 ? 1.0 : -1.0;
	int k = int(cu.x * 4.0 + 0.5);
	vec3 A = k == 0 ? vec3(0.82, 0.030, 0.13) : k == 1 ? vec3(0.03, 0.36, 0.70) : k == 2 ? vec3(0.45, 0.07, 0.62) : k == 3 ? vec3(0.90, 0.34, 0.02) : vec3(0.05, 0.50, 0.28);
	vec3 B = k == 1 ? vec3(0.80, 0.045, 0.26) : k == 3 ? vec3(0.85, 0.62, 0.05) : vec3(0.84, 0.72, 0.65);
	vec3 C = k == 2 ? vec3(0.88, 0.50, 0.04) : k == 4 ? vec3(0.80, 0.62, 0.05) : vec3(0.88, 0.76, 0.70);
	float turns = 2.4 + fract(cu.y * 3.0);
	float s = a * dir * 3.0 + r * turns * 1.9 - run * dir * (0.8 + 0.4 * fract(cu.y * 11.0));
	float f = fract(s), id = mod(floor(s), 3.0);
	vec3 c = id < 1.0 ? A : id < 2.0 ? B : C;
	float rope = sqrt(max(1.0 - pow(f * 2.0 - 1.0, 2.0), 0.0));                       // each rope is round
	c *= 0.40 + 0.70 * rope;
	vec2 rad = p / max(r, 0.02);
	float lit = dot(rad, normalize(vec2(-0.5, 0.85))) * (f - 0.5) * 1.6;
	c *= 1.0 + 0.45 * lit;
	float edge = sqrt(max(1.0 - pow(r, 6.0), 0.0));
	c *= 0.45 + 0.55 * edge;
	c *= 0.86 + 0.20 * dot(p, vec2(-0.35, 0.6));
	vec2 w = p - vec2(-0.34, 0.42);
	float an = 0.9;
	w = mat2(vec2(cos(an), -sin(an)), vec2(sin(an), cos(an))) * w;
	c += vec3(1.0) * smoothstep(1.0, 0.55, length(w / vec2(0.10, 0.34))) * 0.24;
	c += vec3(1.0, 0.8, 0.8) * smoothstep(0.05, 0.0, abs(r - 0.93)) * smoothstep(0.3, 1.0, dot(rad, normalize(vec2(0.6, -0.7)))) * 0.25;
	c *= 0.66 + shine;
	ALBEDO = shown(c);
}
