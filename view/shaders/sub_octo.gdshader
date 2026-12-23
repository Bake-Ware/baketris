shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "sub.gdshaderinc"
uniform int what = 0;             // 0 its face in the helmet's port, 1 an arm
uniform vec2 look = vec2(0.0);
uniform float shut = 0.0;
uniform float hide = 0.0;
varying flat vec4 inst;
varying vec2 q;
varying vec3 wn;
varying vec3 wp;
void vertex() {
	inst = what == 1 ? INSTANCE_CUSTOM : vec4(0.0);
	q = what == 0 ? VERTEX.xy * 2.0 : UV;
	if (what == 1) {                                         // the arm lies along x, 0 to 1, a unit thick at its root: bent here
		float u = VERTEX.x, s = inst.r * 6.28, t = clock * 1.4 + heat_t * 0.7 + s;
		float th = 0.34 * pow(max(1.0 - u, 0.0), 0.8) + 0.03;
		float len = 3.9 * (1.0 - 0.55 * hide);
		float a0 = mix(-0.25, 0.5, inst.g), curl = 2.6 + 0.7 * sin(t * 0.6) + 2.0 * hide;
		float a = a0 + 0.35 * sin(t - u * 3.0) * u + curl * u * u * (inst.b < 0.5 ? 1.0 : -1.0);
		// (the integral of that angle, a few steps of it)
		vec2 at = vec2(0.0);
		for (int i = 0; i < 8; i++) {
			float v = u * (float(i) + 0.5) / 8.0, b = a0 + 0.35 * sin(t - v * 3.0) * v + curl * v * v * (inst.b < 0.5 ? 1.0 : -1.0);
			at += vec2(cos(b), sin(b)) * u / 8.0 * len;
		}
		vec2 n = vec2(-sin(a), cos(a));
		NORMAL = vec3(n * NORMAL.y, NORMAL.z);
		VERTEX = vec3(at + n * VERTEX.y * th, VERTEX.z * th + 0.35 * sin(t * 0.8 + u * 2.0) * u);
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 skin = mix(vec3(0.62, 0.10, 0.22), vec3(0.95, 0.32, 0.12), 0.5 + 0.5 * sin(clock * 0.8 + q.x * 3.0));
	skin = mix(skin, sb_hue(clock * 0.3 + q.x * 0.4) * 0.8 + 0.1, drive_ * 0.8);
	skin = mix(skin, vec3(0.75, 0.72, 0.68), smoothstep(0.0, 0.1, boom_) * smoothstep(1.6, 0.9, boom_));       // it goes white with fright
	vec3 c;
	if (what == 0) {
		float r = length(q);
		if (r > 1.0) discard;
		float px = fwidth(q.x) + fwidth(q.y);
		vec2 h = q - vec2(0.0, -0.15 - 1.3 * hide);
		float d = length(h * vec2(1.0, 0.85)) - 0.82;
		c = vec3(0.004, 0.022, 0.030);
		vec3 k = skin * (0.35 + 0.55 * smoothstep(-0.8, 0.9, h.y)) * (0.8 + 0.4 * vnoise(h * 7.0));
		c = mix(c, k, smoothstep(px, -px, d));
		for (int i = 0; i < 2; i++) {
			float s = i == 0 ? -1.0 : 1.0;
			vec2 e = h - vec2(s * 0.36, 0.26);
			float er = length(e * vec2(1.0, 1.08));
			c = mix(c, skin * 1.05, smoothstep(px, -px, er - 0.37));
			c = mix(c, vec3(0.95, 0.82, 0.30), smoothstep(px, -px, er - 0.30));
			vec2 pu = e - look * 0.11;
			c = mix(c, vec3(0.01), smoothstep(px, -px, length(max(abs(pu) - vec2(0.08, 0.05), 0.0)) - 0.07) );           // a pupil that lies down, as theirs do
			c = mix(c, skin * 0.8, step(er, 0.31) * step(0.5, shut));
			c += smoothstep(0.05, 0.02, length(e - vec2(-0.09, 0.11))) * (1.0 - shut);
		}
		c *= 0.75 + 0.45 * sb_light(wp, vec3(0.0, 0.0, 1.0)).g * 2.0;
		c += vec3(0.6, 0.9, 1.0) * smoothstep(0.05, 0.0, abs(r - 0.86)) * smoothstep(0.7, 0.0, abs(atan(q.y, q.x) - 2.2)) * 0.5;
		c *= 1.0 - 0.7 * smoothstep(0.86, 1.0, r);
	} else {
		vec3 n = normalize(wn);
		float under = smoothstep(0.62, 0.70, q.y) * smoothstep(0.98, 0.90, q.y);                              // suckers along one side
		float su = length(vec2((fract(q.x * 16.0) - 0.5) * 0.9, (q.y - 0.80) * 6.0));
		c = mix(skin, vec3(0.95, 0.62, 0.50), under) * (0.8 + 0.4 * vnoise(vec2(q.x * 30.0, q.y * 9.0)));
		c = mix(c, vec3(0.40, 0.10, 0.12), smoothstep(0.32, 0.26, su) * under);
		c *= sb_light(wp, n) * 1.7 + 0.10;
		c += vec3(0.3, 0.7, 0.8) * pow(1.0 - clamp(abs(n.z), 0.0, 1.0), 3.0) * 0.18;
	}
	ALBEDO = shown(max(c, 0.0));
}
