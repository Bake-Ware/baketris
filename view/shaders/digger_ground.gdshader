shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// the floor of the pit: ruts, puddles
varying vec2 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float n = ifbm(w * vec2(0.5, 1.6)), m = vnoise(w * 3.0);
	vec3 c = mix(vec3(0.20, 0.095, 0.045), vec3(0.42, 0.22, 0.10), n) * (0.75 + 0.45 * m);
	float r = abs(fract(w.y * 0.36 + 0.15 * vnoise(vec2(w.x * 0.2, 1.0))) - 0.5);
	c *= 1.0 - 0.45 * smoothstep(0.14, 0.10, r) * (0.6 + 0.4 * step(0.5, fract(w.x * 1.4)));
	c = mix(c, vec3(0.62, 0.42, 0.26), smoothstep(0.60, 0.66, ifbm(w * vec2(0.22, 0.7) + 9.0)) * 0.7);
	ALBEDO = shown(c * 0.85);
}
