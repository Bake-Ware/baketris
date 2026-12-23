shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// the short curtain over the counter: five strips, waves dyed in it; it swings in the wind of whatever goes on
uniform float blow = 0.0;
uniform float strips = 5.0;
varying float sh;
void vertex() {
	float i = floor(UV.x * strips - 0.0001), dn = UV.y;
	float a = 0.10 * sin(clock * 1.1 + i * 0.9) + 0.05 * sin(clock * 2.3 + i * 2.1 + VERTEX.x) + 0.9 * blow * sin(clock * 6.0 + i * 0.5) + 0.5 * blow;
	VERTEX.z += a * dn * dn * 1.8;
	VERTEX.y += abs(a) * dn * 0.35;
	sh = a + 0.35 * sin(VERTEX.x * 3.0 + clock * 0.7);
}
void fragment() {
	float x = UV.x * strips, i = floor(x), f = fract(x);
	if (UV.y > 0.10 && min(f, 1.0 - f) < 0.012 + 0.012 * UV.y) discard;
	vec2 p = vec2(UV.x * strips, UV.y * 2.0);
	vec3 ind = vec3(0.018, 0.040, 0.13) * (0.8 + 0.3 * vnoise(p * 40.0));
	// the old sea wave: rings in scales
	vec2 g = p * vec2(3.0, 6.0);
	float d = 9.0;
	for (int k = 0; k < 3; k++) {
		float r = floor(g.y) + float(k);
		vec2 e = vec2(fract(g.x + 0.5 * mod(r, 2.0)) - 0.5, (r - g.y) * 0.5);
		float l = length(e);
		if (l < 0.5) { d = l; }
	}
	float ring = smoothstep(0.045, 0.02, abs(fract(d * 6.0) - 0.5) / 6.0 - 0.012);
	vec3 white = vec3(0.62, 0.60, 0.55);
	float on_ = smoothstep(0.62, 0.66, UV.y);
	vec3 c = mix(ind, white, ring * on_ * 0.85 * step(d, 0.5));
	c = mix(c, white, smoothstep(0.020, 0.012, abs(UV.y - 0.64)));
	vec2 m = vec2((f - 0.5), (UV.y - 0.36) * 1.0);
	float r = length(m * vec2(1.0, 1.25));
	c = mix(c, white, smoothstep(0.012, 0.0, abs(r - 0.25) - 0.022) * 0.95);
	c = mix(c, white, step(r, 0.17) * step(abs(fract(m.y * 11.0 + 0.8 * sin(m.x * 14.0) * 0.4) - 0.5), 0.17) * 0.95);
	c *= 0.75 + 0.35 * sh + 0.25;
	c += vec3(0.6, 0.20, 0.06) * 0.06 * (1.0 + heat * 0.3);
	ALBEDO = shown(c);
}
