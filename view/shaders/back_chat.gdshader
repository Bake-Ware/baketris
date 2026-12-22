shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float T = clock * 0.35 + heat_t * 0.25;
	c = mix(vec3(0.62, 0.70, 0.96), vec3(0.95, 0.74, 0.90), smoothstep(-1.0, 1.0, q.y * 0.8 + q.x * 0.35 + 0.2 * sin(clock * 0.2)));
	vec2 gp = fract(q * 5.5 + vec2(0.0, 0.5 * mod(floor(q.x * 5.5), 2.0))) - 0.5;         // small drawings on the wall
	vec2 gi = floor(q * 5.5 + vec2(0.0, 0.5 * mod(floor(q.x * 5.5), 2.0)));
	float gk = ihash(gi), gd = 9.0;
	if (gk < 0.25) gd = abs(length(gp) - 0.16);
	else if (gk < 0.5) gd = abs(max(abs(gp.x), abs(gp.y)) - 0.14);
	else if (gk < 0.75) gd = min(abs(gp.x), abs(gp.y)) + step(0.16, max(abs(gp.x), abs(gp.y)));
	else gd = abs(gp.y - 0.08 * sin(gp.x * 18.0)) + step(0.2, abs(gp.x));
	c = mix(c, vec3(1.0), smoothstep(0.035, 0.015, gd) * 0.22);
	// two columns of talk, going up
	for (int s = 0; s < 2; s++) {
		float sd = s == 0 ? -1.0 : 1.0;
		float y = q.y - T * (s == 0 ? 0.55 : 0.46);
		float id = floor(y / 0.30);
		float fy = y - (id + 0.5) * 0.30;
		for (int k = -1; k <= 1; k++) {
			float i2 = id + float(k);
			float h1 = ihash(vec2(i2, float(s))), h2 = ihash(vec2(i2, float(s) + 5.0));
			float mine = step(0.5, ihash(vec2(i2, float(s) + 9.0)));
			float wd = 0.14 + 0.16 * h1, ht = 0.055 + 0.050 * h2;
			float cx = sd * 1.10 + (mine > 0.5 ? 0.42 - wd : -0.42 + wd);
			float born = clamp((q.y - (-0.95)) * 6.0, 0.0, 1.0);
			vec2 d = vec2(q.x - cx, fy - float(k) * 0.30) / mix(0.4, 1.0, born);
			vec2 e = abs(d) - vec2(wd, ht) + 0.05;
			float b = length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - 0.05;
			float ts = mine > 0.5 ? 1.0 : -1.0;
			vec2 t = d - vec2(ts * wd, -ht);
			b = min(b, max(max(abs(t.x) - 0.035, abs(t.y) - 0.02), t.x * ts * 0.6 + t.y - 0.02));
			vec3 bc = mine > 0.5 ? 0.5 + 0.35 * cos(6.2832 * (h2 + vec3(0.55, 0.25, 0.05))) : vec3(0.95);
			if (b < 0.012) c = mix(c, c * 0.72, smoothstep(0.012, 0.0, b) * 0.35);
			if (b < 0.0) {
				c = bc;
				vec2 tx = d + vec2(wd - 0.035, 0.0);
				float row = floor(tx.y / 0.042);
				float rl = 2.0 * wd - 0.09 - 0.10 * ihash(vec2(row, i2)) * step(row, -0.5);
				float l = step(abs(fract(tx.y / 0.042) - 0.5), 0.18) * step(0.0, tx.x) * step(tx.x, rl) * step(abs(tx.y), ht - 0.022) * step(0.14, inoise(vec2(tx.x * 46.0, row * 7.0 + i2)));
				if (h1 > 0.86) { vec2 hp = vec2(abs(d.x), d.y) * 9.0; l = step(min(length(hp - vec2(0.25, 0.15)) - 0.30, max(hp.x * 0.8 - hp.y * 0.62 - 0.40, hp.y - 0.15)), 0.0); c = mix(c, vec3(0.95, 0.12, 0.30), l); l = 0.0; }
				else if (h1 < 0.12) { l = 0.0; for (int j = 0; j < 3; j++) l = max(l, step(length(d - vec2((float(j) - 1.0) * 0.06, 0.015 * max(0.0, sin(clock * 5.0 - float(j))))), 0.018)); }
				c = mix(c, mine > 0.5 ? vec3(1.0) : vec3(0.30, 0.32, 0.42), l * 0.85);
			}
		}
	}
	// hearts and sparks going up when it is hot
	for (int i = 0; i < 8; i++) {
		float fi = float(i);
		float f = fract(T * (0.5 + 0.3 * ihash(vec2(fi, 1.0))) + ihash(vec2(fi, 2.0)));
		vec2 o = vec2((ihash(vec2(fi, 3.0)) * 2.0 - 1.0) * 1.5 + 0.08 * sin(f * 12.0 + fi), -1.1 + f * 2.2);
		vec2 d = (q - o) / (0.05 + 0.03 * ihash(vec2(fi, 4.0)));
		vec2 hp = vec2(abs(d.x), d.y);
		float h = min(length(hp - vec2(0.38, 0.3)) - 0.45, max(hp.x * 0.8 - hp.y * 0.62 - 0.62, hp.y - 0.3));
		c = mix(c, mix(vec3(1.0, 0.25, 0.45), vec3(1.0, 0.75, 0.2), step(0.5, ihash(vec2(fi, 6.0)))), smoothstep(0.05, -0.05, h) * smoothstep(0.8, 2.0, heat) * (1.0 - f));
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
