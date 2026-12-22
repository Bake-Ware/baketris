shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float hor = -0.26;
	float y = q.y - hor;
	c = mix(vec3(0.55, 0.88, 0.98), vec3(0.05, 0.34, 0.86), smoothstep(0.0, 1.1, y));
	float T = (clock + heat_t * 1.5) * 0.02;
	for (int i = 0; i < 3; i++) {                            // great heaped clouds, in two tones
		float fi = float(i);
		float x = q.x * (1.0 + 0.35 * fi) + T * (1.0 + fi) + fi * 4.1;
		float cell_ = floor(x * 0.9);
		vec2 p = vec2((fract(x * 0.9) - 0.5) / 0.9, y - 0.12 - 0.16 * fi);
		float d = 9.0, dl = 9.0;
		for (int k = 0; k < 7; k++) {
			float fk = float(k);
			vec2 o = vec2((ihash(vec2(cell_ + fk * 3.0, fi)) - 0.5) * 0.62, ihash(vec2(cell_, fk + fi * 9.0)) * 0.20);
			float r = 0.06 + 0.10 * ihash(vec2(fk, cell_ + 2.0));
			d = min(d, length(p - o) - r);
			dl = min(dl, length(p - o - vec2(-0.02, 0.028)) - r);
		}
		if (d < 0.0 && p.y > -0.015) c = dl < -0.012 ? vec3(1.0) : vec3(0.62, 0.78, 0.96);
	}
	if (y < 0.0) {
		c = mix(vec3(0.10, 0.62, 0.78), vec3(0.02, 0.26, 0.66), smoothstep(0.0, -0.6, y));
		float d = 0.10 / (-y + 0.02);
		float wv = sin(q.x * 9.0 * d + sin(d * 6.0 + clock) * 2.0) * sin(d * 16.0 - clock * 2.0);
		if (wv > 0.86) c = vec3(0.85, 0.98, 1.0);
	}
	if (abs(y) < 0.004) c = vec3(0.9, 1.0, 1.0);
	// when it is hot, lines rushing in
	float an = atan(q.y - 0.05, q.x);
	float ray = ihash(vec2(floor(an * 40.0), floor(clock * 14.0)));
	float rr = length(q * vec2(0.75, 1.0));
	if (ray > 0.72 && rr > 0.62 + ray * 0.35 - 0.1 * beat) c = mix(c, vec3(1.0), smoothstep(1.2, 3.0, heat) * 0.85);
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
