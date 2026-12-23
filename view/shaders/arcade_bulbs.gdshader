shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
varying vec2 p;
varying flat float len;
void vertex() {
	len = abs(VERTEX.y);
	p = VERTEX.xy + vec2(0.0, len);
}
void fragment() {                 // a trough with bulbs in it, along y; they chase, faster with the energy, all at once on a clear
	float s = 0.55, i = floor(p.y / s);
	vec2 q = vec2(p.x, p.y - (i + 0.5) * s);
	float px = fwidth(p.x) + fwidth(p.y);
	float r = length(q), e = 0.31 - abs(p.x);
	float run = mod(i - floor(clock * 7.0 + heat_t * 5.0), 4.0);
	float lit = max(run < 1.5 ? 1.0 : 0.20, mood.w * 1.5);
	lit = mix(lit, step(0.5, fract(clock * 4.0)) * 0.6 + 0.4, step(0.6, mood.x) * 0.0);
	vec3 lamp = mix(vec3(1.0, 0.78, 0.42), vec3(1.0, 0.16, 0.08), smoothstep(0.35, 0.9, mood.x));
	vec3 c = vec3(0.045, 0.014, 0.075) * (0.7 + 0.6 * smoothstep(0.0, 0.2, e));
	c += lamp * lit * exp(-r * r * 30.0) * 0.55;
	c = mix(c, lamp * (0.18 + 0.95 * lit) + vec3(1.0) * smoothstep(0.09, 0.0, r) * lit * 0.4, smoothstep(0.155 + px, 0.155 - px, r));
	c += 0.35 * smoothstep(0.045, 0.02, length(q - vec2(-0.05, 0.05)));
	c = mix(c, vec3(0.75, 0.55, 0.85) * 0.75, smoothstep(0.045 + px, 0.045 - px, e));
	ALBEDO = shown(c);
}
