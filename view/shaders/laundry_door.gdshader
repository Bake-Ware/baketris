shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_always;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "laundry.gdshaderinc"
varying flat vec4 inst;
varying float what;               // 0 chrome, 1 glass, 2 the hinge and the handle
varying vec3 wn;
varying vec3 wp;
varying vec3 op;
void vertex() {
	inst = INSTANCE_CUSTOM;
	what = UV2.x;
	op = VERTEX;
	// a blast throws it open; it swings back and shuts
	float t = max(boom_ - 0.05 - 0.16 * fract(inst.r * 7.7), 0.0);
	float a = -2.1 * (1.0 - exp(-t * 14.0)) * (1.0 - smoothstep(1.7, 2.7, t + 0.5 * inst.r)) * (1.0 + 0.12 * sin(t * 13.0) * exp(-t * 2.0));
	mat3 m = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a)));
	const vec3 H = vec3(-2.0, 0.0, 0.0);
	VERTEX = m * (VERTEX - H) + H;
	VERTEX.xy += lc_shake(inst.r);
	NORMAL = m * NORMAL;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
vec3 room(vec3 r) {                // what chrome sees: the tubes above, tiles, the floor
	float y = r.y + 0.06 * sin(r.x * 9.0);
	vec3 c = mix(vec3(0.05, 0.04, 0.08), vec3(0.75, 0.36, 0.42), smoothstep(-0.7, 0.35, y));
	c = mix(c, vec3(0.01, 0.03, 0.05), smoothstep(0.10, 0.0, abs(y + 0.12)));
	c += vec3(1.0, 1.05, 1.1) * smoothstep(0.16, 0.06, abs(y - 0.62)) * 1.1;
	return c;
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD);
	vec3 r = reflect(v, n);
	float al = 1.0;
	vec3 c;
	if (what < 0.25) {
		c = room(r) * (0.75 + 0.25 * n.y) + lc_hue(inst.r * 1.7 + clock * 0.35) * drive_ * 0.35;
	} else if (what < 0.75) {
		float f = pow(1.0 - clamp(abs(dot(n, v)), 0.0, 1.0), 2.0);
		vec2 q = op.xy;
		float win = smoothstep(0.03, 0.0, max(abs(q.x + 0.62 + q.y * 0.25) - 0.26, abs(q.y - 0.75) - 0.42)) * smoothstep(0.02, 0.05, abs(q.y - 0.78)) * smoothstep(0.02, 0.05, abs(q.x + 0.62 + q.y * 0.25));
		float arc = smoothstep(0.07, 0.0, abs(length(q) - 1.42)) * smoothstep(0.2, 0.9, -q.y / 1.42 + q.x * 0.25);
		c = vec3(0.80, 0.95, 1.0);
		al = 0.04 + 0.35 * f + 0.50 * win + 0.40 * arc;
	} else c = room(r) * 0.8;
	ALBEDO = shown(c);
	ALPHA = clamp(al, 0.0, 1.0);
}
