shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "sub.gdshaderinc"
varying vec3 wp;
varying vec3 wn;
varying float what;               // twentieths: 0 brass, 1 copper, 2 white paint, 3 red paint, 4 steel, 5 rubber, 6 the lamp's glass, 7 the red lamp's
void vertex() {
	what = floor(UV2.x * 20.0 + 0.5);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 n = normalize(wn), v = normalize(CAMERA_POSITION_WORLD - wp);
	float ns = vnoise(wp.xy * 2.3 + wp.z), nf = vnoise(wp.xy * 9.0 + wp.z * 5.0);
	vec3 c = what < 0.5 ? vec3(0.78, 0.45, 0.14) : what < 1.5 ? vec3(0.66, 0.26, 0.13) : what < 2.5 ? vec3(0.52, 0.55, 0.50) : what < 3.5 ? vec3(0.62, 0.05, 0.03) : what < 4.5 ? vec3(0.30, 0.34, 0.36) : vec3(0.04, 0.045, 0.05);
	float met = what < 1.5 ? 1.0 : what < 4.5 && what > 3.5 ? 0.8 : 0.35;
	c = mix(c, what < 1.5 ? vec3(0.10, 0.32, 0.26) : vec3(0.22, 0.09, 0.04), smoothstep(0.62, 0.80, ns * 0.65 + nf * 0.35) * 0.75);
	vec3 l = sb_light(wp, n);
	float s = wp.x < 0.0 ? -1.0 : 1.0;
	vec3 h = normalize(normalize(vec3(s * 12.6, 21.5, -2.0) - wp) + v), h2 = normalize(normalize(vec3(s * 17.0, 9.0, -1.0) - wp) + v);
	vec3 o = c * l * 1.2;
	o += mix(vec3(1.0), c, 0.5) * (vec3(1.3, 0.85, 0.45) * pow(max(dot(n, h), 0.0), 26.0) * sb_power() * 0.75 + (s < 0.0 ? vec3(0.15, 0.75, 0.95) : vec3(0.15, 0.85, 0.50)) * pow(max(dot(n, h2), 0.0), 16.0) * 0.35) * met;
	if (what > 5.5 && what < 6.5) o = vec3(1.35, 0.98, 0.55) * sb_power() + vec3(0.03, 0.03, 0.02);
	if (what > 6.5) o = vec3(0.16, 0.01, 0.01) + vec3(1.5, 0.12, 0.06) * sb_alarm() * (0.4 + 0.6 * pow(0.5001 + 0.5 * cos(clock * 4.0), 3.0));
	ALBEDO = shown(o);
}
