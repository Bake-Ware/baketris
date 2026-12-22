shader_type spatial;
render_mode unshaded;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// GARDEN's lawn, mown in stripes, with a path of stepping stones to the gate; daisies in it
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float n = vnoise(p * vec2(14.0, 6.0)), m = vnoise(p * 0.35);
	vec3 c = mix(vec3(0.030, 0.105, 0.025), vec3(0.085, 0.215, 0.040), n * 0.6 + 0.4 * step(0.0, sin(p.x * 1.3)));
	vec2 g = p * 1.6, i = floor(g);
	float h = ihash(i);
	c = mix(c, vec3(0.95, 0.90, 0.80), step(0.88, h) * smoothstep(0.16, 0.10, length(fract(g) - 0.5)));
	vec2 q = vec2(p.x + 0.6 * sin(p.y * 0.5), p.y);
	vec2 s = vec2(q.x, fract(q.y / 2.6) * 2.6 - 1.3);
	float st = length(s * vec2(0.62, 1.0)) - 0.95 + 0.12 * n;
	c = mix(c, vec3(0.30, 0.27, 0.25) * (0.7 + 0.5 * n), smoothstep(0.05, -0.05, st));
	c *= vec3(1.1, 0.95, 0.80) * (0.75 + 0.5 * m) + vec3(1.0, 0.5, 0.2) * 0.4 * smoothstep(-8.0, -40.0, p.y);
	ALBEDO = mix(c, vec3(0.20, 0.070, 0.085), smoothstep(-10.0, -45.0, p.y) * 0.6);
	ALBEDO = shown(ALBEDO);
}
