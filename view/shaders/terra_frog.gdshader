shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
uniform int what = 0;             // 0 its body (UV2.x: 0.5 a thigh, 1 a toe), 1 its throat, 2 an eye
uniform vec2 look = vec2(0.0);
uniform float shut = 0.0;
uniform float side = 1.0;
varying vec3 wn;
varying vec3 op;
varying float at;
void vertex() {
	op = VERTEX;
	at = UV2.x;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 n = normalize(wn), p = what == 0 ? op : normalize(op);
	const vec3 SUN = vec3(-0.45, 0.72, 0.53);
	float lam = clamp(dot(n, SUN), 0.0, 1.0);
	vec3 c = vec3(0.20, 0.62, 0.06);
	if (what == 0) {
		c = mix(vec3(0.10, 0.46, 0.05), vec3(0.42, 0.80, 0.09), smoothstep(-0.5, 0.7, op.y));
		c = mix(c, vec3(0.95, 0.90, 0.40), smoothstep(-0.10, -0.30, op.y) * smoothstep(0.1, 0.4, op.z) * step(at, 0.25) * 0.8);          // a pale belly
		float band = smoothstep(0.35, 0.45, abs(fract(op.y * 3.4 + op.z * 1.2) - 0.5));
		if (at > 0.25 && at < 0.75) c = mix(c, mix(vec3(0.05, 0.20, 0.75), vec3(0.95, 0.75, 0.15), band), smoothstep(0.15, -0.25, op.y) * 0.9);
		if (at > 0.75) c = vec3(1.0, 0.32, 0.03);
		float mouth = abs(op.y - 0.30 - 0.10 * op.x * op.x) - 0.012;
		if (op.z > 0.5) c *= 1.0 - 0.75 * smoothstep(0.02, 0.0, mouth) * step(abs(op.x), 0.46);
	} else if (what == 1) c = mix(vec3(0.98, 0.92, 0.62), vec3(0.75, 0.88, 0.35), smoothstep(0.0, 0.8, p.y));
	else {
		vec2 q = p.xy - look * 0.42;
		float r = length(q);
		c = mix(vec3(0.95, 0.10, 0.02), vec3(1.0, 0.45, 0.05), smoothstep(0.75, 0.25, r) * (0.7 + 0.3 * sin(atan(q.y, q.x) * 18.0)));
		c = mix(c, vec3(0.0), smoothstep(0.03, -0.03, length(q * vec2(2.4, 1.0)) - 0.46));
		c = mix(c, vec3(0.16, 0.50, 0.05), step(1.1 - 2.2 * shut, p.y));
	}
	vec3 h = normalize(SUN + vec3(0.0, 0.0, 1.0));
	c = c * (vec3(0.26, 0.32, 0.30) + vec3(1.0, 0.98, 0.82) * lam) + vec3(1.0) * pow(clamp(dot(n, h), 0.0, 1.0), what == 2 ? 90.0 : 45.0) * (what == 2 ? 1.0 : 0.55);
	c += vec3(0.5, 0.8, 0.2) * pow(1.0 - clamp(n.z, 0.0, 1.0), 3.0) * 0.25;
	ALBEDO = shown(c);
}
