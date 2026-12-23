shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// the machines: painted steel in flat light, its edges worn and its lower parts muddy
uniform vec3 col_ : source_color = vec3(0.95, 0.68, 0.08);
uniform int kind = 0;          // 0 paint, 1 bare steel, 2 glass, 3 warning stripes, 4 a track (roll: how far it has gone), 5 a tyre
uniform float roll = 0.0;
uniform float far = 0.0;       // how much dust there is before it
uniform vec3 dust_ : source_color = vec3(0.78, 0.58, 0.38);
uniform float mud = 0.0;       // up to what height (world)
varying vec3 lp; varying vec3 wn; varying vec3 ln; varying vec3 wp;
void vertex() { lp = VERTEX; ln = NORMAL; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 col = lin(col_), dust = lin(dust_);
	vec3 n = normalize(wn);
	vec2 q = abs(ln.z) > 0.6 ? lp.xy : (abs(ln.x) > 0.6 ? lp.zy : lp.xz);
	float lam = clamp(dot(n, normalize(vec3(-0.45, 0.75, 0.50))) * 0.62 + 0.42, 0.0, 1.0);
	vec3 c = col;
	float r1 = vnoise(q * 2.3 + 5.0), r2 = vnoise(q * 11.0);
	if (kind == 3) c = mix(col, vec3(0.025), step(0.5, fract((q.x + q.y) * 1.3)));
	if (kind == 1) c = mix(col, vec3(0.62, 0.58, 0.52), smoothstep(0.55, 0.75, r1 * 0.6 + r2 * 0.4) * 0.6);
	if (kind == 4) { float s = fract((abs(ln.y) > 0.5 ? lp.x : lp.x + lp.y * 0.0) * 1.6 + roll); c *= abs(ln.z) > 0.6 ? 1.0 : 0.55 + 0.7 * step(0.25, s); }
	if (kind == 5) { float an = atan(lp.z, lp.x) / 6.2832 * 18.0 + roll; c *= 0.6 + 0.7 * step(0.3, fract(an + sign(lp.y) * 0.2)); }
	c *= 0.30 + 0.86 * lam;
	if (kind == 2) { float g = smoothstep(0.35, 0.65, fract((q.x * 0.6 - q.y * 0.5) * 0.7 + 0.2)); c = mix(vec3(0.05, 0.10, 0.12), vec3(0.62, 0.78, 0.80), g * 0.55 + 0.15 * lam); }
	else {
		c = mix(c, vec3(0.20, 0.11, 0.055) * (0.5 + 0.7 * lam), smoothstep(0.56, 0.72, r1 * 0.55 + r2 * 0.45) * 0.55);
		c = mix(c, vec3(0.30, 0.18, 0.09) * (0.4 + 0.8 * lam), smoothstep(mud + 1.0, mud - 0.6, wp.y + r1 * 1.4) * 0.8);
	}
	c = mix(c, dust * 0.62, far);
	ALBEDO = shown(c * (1.0 - 0.20 * mood.x));
}
