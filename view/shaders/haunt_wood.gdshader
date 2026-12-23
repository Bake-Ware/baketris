shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "haunt.gdshaderinc"
varying vec3 wp;
varying vec3 wn;
varying vec3 op;
varying float what;               // twentieths: 0 polished wood, 1 the carpet, 2 brass, 3 the stairs' side, 4 steel, 5 a red plume, 6 black, 7 stone
void vertex() {
	what = floor(UV2.x * 20.0 + 0.5);
	op = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 n = normalize(wn), v = normalize(CAMERA_POSITION_WORLD - wp), c;
	float sh = 0.0, pw = 30.0, s = wp.x < 0.0 ? -1.0 : 1.0;
	if (what < 0.5 || (what > 2.5 && what < 3.5)) {
		float gr = vnoise(vec2(op.x * 1.1 + op.z * 9.0, op.y * 11.0)) * 0.55 + vnoise(vec2(op.x * 2.3, op.y * 27.0)) * 0.45;
		c = mix(vec3(0.075, 0.026, 0.012), vec3(0.26, 0.105, 0.045), gr);
		sh = 0.55;
		if (what > 2.5) {                                    // its panels lean with the stairs
			c *= 1.15;
			float x = abs(wp.x) - 6.4, y = wp.y - (8.6 - x * 0.905);
			vec2 e2 = vec2(0.5 - abs(fract(x / 2.1) - 0.5), 1.0);
			float top = -y - 1.1, bt = wp.y + 2.2, e = min(e2.x * 2.1 - 0.16, min(top * 0.74, bt));
			c *= 1.0 - 0.65 * smoothstep(0.07, 0.02, abs(e));
			c *= 1.0 + 1.1 * smoothstep(0.05, 0.12, e) * smoothstep(0.26, 0.16, e) * (top * 0.74 < min(e2.x * 2.1 - 0.16, bt) ? -0.6 : bt < e2.x * 2.1 - 0.16 ? 1.0 : 0.3);
			c *= 0.55 + 0.45 * smoothstep(-3.0, 2.0, wp.y);
		}
	} else if (what < 1.5) {
		float b = smoothstep(0.18, 0.12, abs(abs(op.z + 7.6) - 1.25));
		c = mix(vec3(0.34, 0.018, 0.030), vec3(0.62, 0.36, 0.10), b) * (0.75 + 0.45 * vnoise(op.xz * 9.0 + op.y * 7.0));
	} else if (what < 2.5) { c = vec3(0.62, 0.36, 0.11) * (0.8 + 0.3 * vnoise(op.xy * 5.0)); sh = 1.2; pw = 18.0; }
	else if (what < 4.5) {
		c = vec3(0.26, 0.29, 0.33) * (0.75 + 0.4 * vnoise(op.xy * 4.0 + op.z));
		c = mix(c, vec3(0.16, 0.07, 0.03), smoothstep(0.62, 0.80, vnoise(op.xy * 2.6 + 9.0) * 0.7 + vnoise(op.xy * 9.0) * 0.3) * 0.6);
		sh = 1.6; pw = 14.0;
		c += vec3(0.10, 0.16, 0.24) * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.0);
	} else if (what < 5.5) c = vec3(0.50, 0.02, 0.05) * (0.6 + 0.6 * vnoise(vec2(op.x * 14.0, op.y * 3.0)));
	else if (what < 6.5) c = vec3(0.006);
	else c = vec3(0.17, 0.18, 0.17) * (0.7 + 0.5 * vnoise(op.xy * 3.0));
	vec3 l = hm_light(wp, n), o = c * l * 2.1;
	vec3 h1 = normalize(normalize(vec3(s * 17.4, 8.6, -5.0) - wp) + v), h2 = normalize(normalize(vec3(s * 18.4, 3.0, 5.0) - wp) + v), h3 = normalize(normalize(vec3(-s * 0.3, 0.8, 0.5)) + v);
	o += sh * (hm_fire() * (pow(max(dot(n, h1), 0.0), pw) * hm_lit(0.5) + pow(max(dot(n, h2), 0.0), pw) * hm_lit(0.2)) * 0.45 + vec3(0.25, 0.42, 0.62) * pow(max(dot(n, h3), 0.0), pw) * (0.28 + 2.0 * bolt));
	ALBEDO = shown(o);
}
