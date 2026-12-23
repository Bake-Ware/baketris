shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
uniform int what = 0;             // 0 the shell (UV: along the winding, round it), 1 the snail itself (UV: tail to head, round it)
uniform float tuck = 0.0;         // drawn in
uniform float go = 0.0;           // how far it has crept
uniform vec3 col : source_color = vec3(0.85, 0.45, 0.15);
uniform float dim = 1.0;
varying vec3 wn;
varying vec3 op;
void vertex() {
	op = VERTEX;
	if (what == 1) {
		float u = UV.x;
		vec3 v = VERTEX;
		// waves run along its foot, and the whole of it stretches as it goes
		float w = sin(u * 26.0 - go * 9.0);
		v.y += w * 0.018 * smoothstep(0.12, 0.0, v.y);
		v.x *= 1.0 + 0.05 * sin(go * 4.5);
		v = mix(v, vec3(-0.05 + v.x * 0.12, 0.16 + v.y * 0.3, v.z * 0.5), tuck);
		VERTEX = v;
	}
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 n = normalize(wn);
	const vec3 SUN = vec3(-0.45, 0.70, 0.55);
	float lam = clamp(dot(n, SUN), 0.0, 1.0);
	vec3 c;
	float sp = pow(clamp(dot(n, normalize(SUN + vec3(0.0, 0.0, 1.0))), 0.0, 1.0), 40.0);
	if (what == 0) {
		float r = fract(UV.y);
		c = mix(lin(col) * 0.62, mix(lin(col), vec3(1.0, 0.80, 0.42), 0.45), 0.5 + 0.5 * cos(r * 6.2832));
		c = mix(c, vec3(0.13, 0.04, 0.015), smoothstep(0.075, 0.035, abs(r - 0.20)) * 0.85 + smoothstep(0.05, 0.02, abs(r - 0.36)) * 0.6);
		c *= 0.88 + 0.16 * sin(UV.x * 160.0) * smoothstep(0.1, 0.4, UV.x) + 0.10 * (vnoise(vec2(UV.x * 40.0, r * 5.0)) - 0.5);
		c = c * (vec3(0.28, 0.32, 0.36) + vec3(1.05, 0.98, 0.84) * lam) + vec3(1.0, 1.0, 0.92) * sp * 0.75;
		c += lin(col) * pow(1.0 - clamp(n.z, 0.0, 1.0), 3.0) * 0.5;
	} else {
		float bump = vnoise(vec2(UV.x * 26.0, UV.y * 13.0));
		c = mix(vec3(0.50, 0.26, 0.10), vec3(0.95, 0.68, 0.34), smoothstep(0.35, 0.65, bump) * 0.35 + 0.45 * UV.x + 0.2);
		c = c * (vec3(0.34, 0.34, 0.34) + vec3(0.95, 0.90, 0.75) * lam) + vec3(1.0) * sp * 0.7;
	}
	ALBEDO = shown(c * dim);
}
