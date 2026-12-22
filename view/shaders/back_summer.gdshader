shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float hor = 0.02;
	float y = q.y - hor;
	float T = clock * 0.8 + heat_t * 0.5;
	if (y > 0.0) {
		c = mix(vec3(0.62, 0.90, 0.98), vec3(0.06, 0.42, 0.90), smoothstep(0.0, 0.95, y));
		for (int i = 0; i < 2; i++) {
			vec2 u = vec2(q.x * (1.0 + 0.5 * float(i)) + T * 0.01 * (1.0 + float(i)) + float(i) * 5.0, y * 2.4 - 0.5 - 0.3 * float(i));
			float n = ifbm(u * 1.9);
			float w = smoothstep(0.50, 0.66, n) * smoothstep(0.0, 0.25, y) * smoothstep(1.2, 0.4, y);
			c = mix(c, mix(vec3(0.82, 0.90, 0.98), vec3(1.0), smoothstep(0.55, 0.75, n)), w * 0.92);
		}
		vec2 s = q - vec2(-1.02, 0.66);
		c += vec3(1.0, 0.92, 0.62) * (exp(-dot(s, s) * 26.0) * 1.4 + exp(-length(s) * 2.8) * 0.24);
		float an = atan(s.y, s.x);
		c += vec3(1.0, 0.95, 0.7) * smoothstep(0.2, 1.0, sin(an * 14.0 + clock * 0.4)) * exp(-length(s) * 1.7) * (0.10 + 0.09 * heat);
		for (int i = 0; i < 3; i++) {                          // sails
			float fi = float(i);
			vec2 d = (q - vec2(fract(ihash(vec2(fi, 2.0)) + clock * 0.006 * (1.0 + fi)) * 3.8 - 1.9, hor)) / (0.07 + 0.04 * fi);
			d.x += 0.05 * sin(clock + fi);
			if (d.y > 0.12 && d.y < 1.6 && d.x > -0.02 && d.x < (1.6 - d.y) * 0.5) c = i == 0 ? vec3(0.95, 0.25, 0.20) : i == 1 ? vec3(0.98) : vec3(1.0, 0.75, 0.1);
			if (d.y > 0.12 && d.y < 1.2 && d.x < -0.06 && d.x > -(1.2 - d.y) * 0.4) c = vec3(0.95);
			if (d.y > 0.0 && d.y < 0.12 && abs(d.x) < 0.5 - d.y) c = vec3(0.20, 0.12, 0.08);
		}
	} else {
		float sh_ = -0.36 + 0.025 * sin(q.x * 3.0 + 0.6 * sin(T * 0.5)) + 0.035 * sin(T * 0.7 + q.x * 0.6);
		if (q.y > sh_) {
			float d = 0.06 / (-y + 0.02);
			c = mix(vec3(0.05, 0.58, 0.72), vec3(0.04, 0.26, 0.66), smoothstep(0.42, 0.0, -y));
			c = mix(vec3(0.42, 0.90, 0.82), c, smoothstep(0.0, 0.22, q.y - sh_));
			float wv = inoise(vec2(q.x * 7.0 * d + T * 0.3, d * 12.0 - T * 1.4)) * 0.6 + inoise(vec2(q.x * 15.0 * d - T * 0.4, d * 22.0 - T * 2.0)) * 0.4;
			c += vec3(0.9, 1.0, 1.0) * step(0.71, wv) * 0.28;
			float gl = exp(-abs(q.x + 1.02) * 1.6);
			c += vec3(1.0, 0.98, 0.8) * step(0.66, wv) * gl * 0.55;
			float fo = q.y - sh_ - 0.03 * inoise(vec2(q.x * 14.0, T));
			c = mix(c, vec3(1.0), smoothstep(0.030, 0.0, abs(fo - 0.012)) * (0.55 + 0.45 * inoise(q * vec2(40.0, 60.0))));
			float f2 = q.y - sh_ - 0.10 - 0.02 * sin(q.x * 5.0 + T) ;
			c = mix(c, vec3(1.0), smoothstep(0.014, 0.0, abs(f2)) * step(0.5, inoise(vec2(q.x * 9.0, T * 0.7))) * 0.7);
		} else {
			float g = ihash(floor(q * 240.0));
			float rip = sin(q.y * 70.0 + 3.0 * inoise(q * 4.0) + q.x * 8.0);
			c = mix(vec3(0.82, 0.62, 0.36), vec3(0.98, 0.84, 0.58), 0.5 + 0.2 * rip + 0.3 * (g - 0.5));
			c = mix(vec3(0.60, 0.44, 0.28), c, smoothstep(0.0, 0.07, sh_ - q.y));
		}
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
