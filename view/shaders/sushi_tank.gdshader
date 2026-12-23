shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// a tank of live fish in the wall: they swim their rounds, look round at the piece, and all dart off when something goes bang
uniform float dart = 0.0;
uniform float near = 0.0;            // danger: they crowd to the top
uniform vec2 look = vec2(0.0);
float fish(vec2 p, float t, out float along, out float across) {
	float s = 0.5 - p.x;                                             // 0 the nose, 1 the tail
	p.y -= 0.10 * s * s * sin(t - s * 4.0);
	float w = 0.26 * sqrt(max(s, 0.0)) * (1.0 - 0.80 * smoothstep(0.25, 0.95, s)) * 1.3;
	along = s;
	across = p.y / max(w, 0.02);
	float d = s > 0.0 && s < 1.0 ? smoothstep(w, w - 0.03, abs(p.y)) : 0.0;
	float f = s - 0.94;
	d = max(d, step(0.0, f) * step(f, 0.30) * smoothstep(0.02, 0.0, abs(p.y) - 0.04 - f * 0.8) * step(f, 0.18 + abs(p.y) * 0.6));
	float fin = p.y - w;
	d = max(d, 0.8 * step(0.28, s) * step(s, 0.72) * step(0.0, fin) * step(fin, 0.12 * smoothstep(0.75, 0.3, s)));
	return d;
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.35, 1.0);
	vec2 b = abs(p) - vec2(1.35, 1.0) + 0.07;
	float fr = max(b.x, b.y);
	float surf = 0.80 + 0.018 * sin(p.x * 9.0 + clock * 1.6) + 0.012 * sin(p.x * 17.0 - clock * 2.3);
	float ray = inoise(vec2(p.x * 3.0 + p.y * 0.9 + clock * 0.12, clock * 0.15)) * smoothstep(-1.0, 0.9, p.y);
	vec3 c = mix(vec3(0.01, 0.09, 0.12), vec3(0.08, 0.42, 0.44), smoothstep(-1.0, 0.9, p.y)) + vec3(0.20, 0.42, 0.34) * ray * ray * 0.7;
	// weed and stones at the back
	float w1 = p.x + 0.10 * sin(p.y * 4.0 + clock * 0.8) * (p.y + 1.0);
	float wd = abs(fract(w1 * 2.2 + 0.1) - 0.5) / 2.2;
	c = mix(c, vec3(0.02, 0.16, 0.08), smoothstep(0.045, 0.03, wd + 0.05 * (p.y + 0.5)) * step(0.3, ihash(vec2(floor(w1 * 2.2 + 0.1), 4.0))));
	float st = -0.78 + 0.10 * vnoise(vec2(p.x * 4.0, 1.0));
	if (p.y < st) c = mix(vec3(0.10, 0.09, 0.07), vec3(0.34, 0.30, 0.22), vnoise(p * 13.0)) * (0.5 + 0.5 * smoothstep(-0.1, 0.0, p.y - st));
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		float T = clock * (0.20 + 0.045 * fi) + heat_t * 0.05 + fi * 2.6 + dart * 1.3;
		float s = cos(T) > 0.0 ? 1.0 : -1.0;
		vec2 at = vec2(sin(T) * 0.86, mix(-0.44 + 0.31 * fi, 0.50 + 0.07 * fi, near) + 0.07 * sin(T * 2.3 + fi));
		vec2 q = (p - at) / (0.52 - 0.05 * fi);
		q.x *= s / max(abs(cos(T)) * 1.6, 0.35) * 1.0 > 0.0 ? s * max(1.0, 0.42 / max(abs(cos(T)), 0.18)) : s;
		if (abs(q.x) < 0.85 && abs(q.y) < 0.45) {
			float al, ac;
			float d = fish(q, clock * 7.0 + fi * 2.0 + dart * 30.0, al, ac);
			vec3 fc = i == 0 ? vec3(0.75, 0.10, 0.06) : i == 1 ? vec3(0.42, 0.52, 0.58) : i == 2 ? vec3(0.85, 0.42, 0.06) : vec3(0.70, 0.62, 0.50);
			fc *= 0.55 + 0.65 * smoothstep(-0.9, 0.7, ac);
			fc = mix(fc, vec3(0.9, 0.85, 0.75), smoothstep(-0.2, -0.8, ac) * 0.7);
			vec2 sc = vec2(al * 17.0, ac * 3.4 + 0.5 * mod(floor(al * 17.0), 2.0));
			fc *= 0.86 + 0.25 * smoothstep(0.25, 0.5, length(fract(sc) - 0.5)) * step(0.22, al);
			if (i == 1) fc *= 1.0 - 0.6 * step(0.3, al) * smoothstep(0.2, 0.1, abs(fract(al * 6.0) - 0.5)) * step(0.0, ac);
			vec2 ey = q - vec2(0.37, 0.045);
			float er = length(ey);
			fc = mix(fc, vec3(0.95, 0.92, 0.75), smoothstep(0.052, 0.042, er));
			fc = mix(fc, vec3(0.01), smoothstep(0.032, 0.024, length(ey - look * vec2(s, 1.0) * 0.016)));
			c = mix(c, fc * (0.75 + 0.5 * ray), d);
		}
	}
	// bubbles
	vec2 bg = vec2(p.x * 9.0, p.y * 3.0 - clock * 1.4 - ihash(vec2(floor(p.x * 9.0), 1.0)) * 9.0);
	float bh = ihash(floor(bg));
	vec2 be = (fract(bg) - 0.5) / vec2(9.0, 3.0);
	float br = length(be - vec2(0.012 * sin(clock * 5.0 + bh * 20.0), 0.0)) - 0.012 - 0.012 * fract(bh * 7.0);
	c += vec3(0.5, 0.8, 0.8) * step(0.78 - 0.4 * dart, bh) * smoothstep(0.008, 0.0, abs(br)) * 0.8 * step(p.y, surf);
	if (p.y > surf) c = vec3(0.05, 0.06, 0.055);
	c += vec3(0.8, 1.0, 0.95) * smoothstep(0.018, 0.0, abs(p.y - surf)) * 0.6;
	// its glass, and its frame
	c += vec3(0.5, 0.6, 0.6) * smoothstep(0.12, 0.0, abs(p.x + p.y * 0.5 + 0.65) - 0.10) * 0.12;
	vec3 wood = mix(vec3(0.05, 0.018, 0.008), vec3(0.14, 0.05, 0.02), vnoise(b.x > b.y ? p * vec2(50.0, 3.0) : p * vec2(3.0, 50.0)));
	c = mix(c, wood * (1.4 - 0.8 * smoothstep(0.0, 0.07, fr)), smoothstep(-0.006, 0.0, fr));
	ALBEDO = shown(c);
}
