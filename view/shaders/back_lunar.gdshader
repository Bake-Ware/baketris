shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float y = q.y;
	c = mix(vec3(0.46, 0.05, 0.03), vec3(0.05, 0.008, 0.035), smoothstep(-0.5, 0.85, y));
	vec2 m = q - vec2(0.95, 0.50);
	float r = length(m);
	c += vec3(1.0, 0.70, 0.30) * exp(-max(r - 0.24, 0.0) * 3.0) * 0.30;
	if (r < 0.25) c = mix(vec3(1.0, 0.90, 0.62), vec3(0.95, 0.72, 0.36), smoothstep(0.45, 0.65, ifbm(m * 7.0)));
	for (int i = 0; i < 3; i++) {                              // curled clouds, gilt at the edge
		float fi = float(i);
		vec2 u = vec2(q.x * 1.5 + (clock + heat_t * 0.5) * (0.02 + 0.015 * fi) + fi * 4.0, (y - 0.62 + fi * 0.28) * 3.0);
		float id = floor(u.x);
		vec2 f = vec2(fract(u.x) - 0.5, u.y - (ihash(vec2(id, fi)) - 0.5) * 0.7);
		float d = 9.0, ln = 9.0;
		for (int k = 0; k < 3; k++) { vec2 o = f - vec2((float(k) - 1.0) * 0.22, 0.05 * mod(float(k), 2.0)); float rr = length(o * vec2(1.0, 0.85)); d = min(d, rr - 0.17); ln = min(ln, abs(rr - 0.17)); ln = min(ln, abs(rr - 0.09) + step(0.0, o.x * 0.5 - o.y)); }
		d = min(d, max(abs(f.y + 0.13) - 0.05, abs(f.x) - 0.40));
		if (ihash(vec2(id, fi + 3.0)) > 0.45) { c = mix(c, vec3(0.55, 0.08, 0.05), smoothstep(0.02, -0.02, d) * 0.75); c = mix(c, vec3(1.0, 0.74, 0.28), smoothstep(0.03, 0.012, ln) * smoothstep(0.06, 0.0, d) * 0.75); }
	}
	for (int i = 0; i < 2; i++) {                              // roofs with their corners up
		float fi = float(i);
		float x = q.x * (2.6 - fi * 0.8) + fi * 1.7;
		float id = floor(x), f = fract(x) - 0.5;
		float h = -0.30 - 0.22 * fi + 0.28 * ihash(vec2(id, fi)) + 0.22 * smoothstep(0.2, 1.1, abs(q.x));
		for (int s = 0; s < 3; s++) {
			float fs = float(s);
			float top = h - fs * 0.16, w = 0.26 + fs * 0.09;
			float ax = abs(f);
			float eave = top + 0.05 * pow(ax / w, 3.0) - 0.035 * (1.0 - ax / w) * 0.0;
			float roof = max(q.y - eave - 0.045 * (1.0 - ax / w), eave - 0.035 - q.y);
			if (ax < w && roof < 0.0) c = mix(vec3(0.12, 0.02, 0.03), vec3(0.95, 0.66, 0.22), step(abs(q.y - eave + 0.028), 0.006) + 0.12 * step(0.5, fract(f * 40.0)));
			if (ax < w * 0.78 && q.y < eave - 0.03 && q.y > top - 0.17) { c = vec3(0.10, 0.015, 0.02) * (1.0 + fi * 0.4); if (abs(fract(f * 11.0) - 0.5) < 0.30 && fract((q.y - top) * 14.0) > 0.25) c = vec3(1.0, 0.62, 0.22) * (0.45 + 0.12 * heat); }
		}
		if (q.y < h - 0.48) c = vec3(0.05, 0.010, 0.018);
	}
	c += vec3(0.9, 0.35, 0.10) * exp(-max(q.y + 0.9, 0.0) * 4.0) * 0.16 * (1.0 + 0.3 * heat + 0.3 * beat * heat * 0.4);
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
