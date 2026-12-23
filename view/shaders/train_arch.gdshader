shader_type spatial;
render_mode cull_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// the viaduct: brick arches, one after another; UV over the whole of its front
uniform float arches = 12.0;
uniform float dim = 0.0;
uniform vec2 size = vec2(60.0, 6.0);
void fragment() {
	vec2 p = vec2(UV.x * size.x, (1.0 - UV.y) * size.y);
	float w = size.x / arches;
	float x = mod(p.x, w) - w * 0.5;
	float R = w * 0.5 - 0.55, spring = size.y - 1.0 - R;
	float d = p.y < spring ? abs(x) - R : length(vec2(x, p.y - spring)) - R;
	if (d < 0.0) discard;
	vec2 b = p * vec2(1.9, 4.4);
	b.x += 0.5 * mod(floor(b.y), 2.0);
	vec3 c = mix(vec3(0.20, 0.060, 0.032), vec3(0.42, 0.155, 0.080), ihash(floor(b))) * (0.75 + 0.4 * vnoise(p * 3.0));
	vec2 e = abs(fract(b) - 0.5);
	c = mix(c, vec3(0.30, 0.25, 0.20), max(step(0.455, e.x), step(0.42, e.y)) * 0.8);
	if (d < 0.34) {                                                 // the ring of voussoirs
		float a = p.y < spring ? p.y * 2.2 : atan(p.y - spring, x) * R * 2.2;
		c = mix(vec3(0.44, 0.36, 0.26), vec3(0.60, 0.50, 0.36), ihash(vec2(floor(a), 3.0))) * (1.0 - 0.6 * step(0.44, abs(fract(a) - 0.5)));
	}
	if (p.y > size.y - 0.42) c = vec3(0.52, 0.43, 0.31) * (0.8 + 0.3 * vnoise(p * vec2(1.0, 9.0)));
	c *= 0.55 + 0.45 * smoothstep(0.0, 5.0, p.y);
	c *= mix(vec3(1.0), vec3(0.15, 0.15, 0.30), dim);
	c += dim * vec3(0.50, 0.17, 0.03) * exp(-pow((x) * 1.1, 2.0) - max(p.y - 0.6, 0.0) * 0.55) * step(d, 0.9);     // lamps under them
	ALBEDO = shown(c);
	ROUGHNESS = 0.9;
	EMISSION = shown(c * 0.08);
}
