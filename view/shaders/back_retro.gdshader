shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float hor = -0.16;
	float y = q.y - hor;
	// the evening goes on with the level: the sun sinks into the sea, the sky with it; danger is a red one
	float down = mood.y;
	c = mix(mix(vec3(0.95, 0.20, 0.42), vec3(0.34, 0.05, 0.50), down), mix(vec3(0.22, 0.02, 0.36), vec3(0.05, 0.02, 0.22), down), smoothstep(0.0, 0.62, y));
	c = mix(c, vec3(1.0, 0.10, 0.10) * (0.35 + 0.65 * smoothstep(0.5, 0.0, y)), mood.x * 0.55);
	c = mix(c, vec3(0.02, 0.005, 0.10), smoothstep(0.35, 1.05, y));
	vec2 sc = floor(q * 90.0);
	c += step(0.993, ihash(sc)) * smoothstep(0.3, 0.9, y) * (0.5 + 0.5 * sin(clock * 2.0 + ihash(sc + 3.0) * 60.0));
	// the sun, cut by the mist
	vec2 s = q - vec2(0.0, hor + 0.42 - 0.74 * down);
	float r = length(s);
	float R = 0.56 + 0.015 * beat * heat + 0.05 * mood.x;
	s.x += mood.x * 0.05 * sin(s.y * 26.0 + clock * 3.0) * smoothstep(0.3, -0.5, s.y);              // (and it will not hold still)
	float cut = fract(s.y * 9.0 + (clock + heat_t) * 0.12);
	float w = mix(0.0, 0.62, smoothstep(0.30, -0.5, s.y));
	if (r < R && cut > w && y > 0.0) c = mix(vec3(1.0, 0.18, 0.46), vec3(1.0, 0.86, 0.22), smoothstep(-0.45, 0.5, s.y)) * 1.15;
	c += vec3(1.0, 0.25, 0.45) * exp(-max(r - R, 0.0) * 4.0) * 0.26 * (1.0 - 0.5 * down) * step(0.0, y) * (1.0 + 0.2 * heat);
	// mountains, drawn in their edges
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		float x = q.x * (2.6 - fi) + fi * 5.0;
		float m = abs(fract(x) - 0.5) * 2.0, m2 = abs(fract(x * 2.3 + 0.3) - 0.5) * 2.0;
		float h = (0.05 + 0.20 * m * ihash(vec2(floor(x), fi)) + 0.07 * m2) * smoothstep(0.15, 0.9, abs(q.x)) * (1.4 - fi * 0.5);
		if (y > 0.0 && y < h) {
			c = mix(vec3(0.05, 0.01, 0.14), vec3(0.14, 0.02, 0.24), fi);
			float ln = min(abs(fract(y * 26.0 + m * 1.6) - 0.5), abs(fract(x * 8.0 + y * 18.0) - 0.5));
			c += vec3(0.1, 0.75, 1.0) * smoothstep(0.10, 0.0, ln) * 0.40 * (1.0 - fi * 0.4);
			c += vec3(0.4, 0.9, 1.0) * smoothstep(0.012, 0.0, h - y) * 0.8;
		}
	}
	if (y < 0.0) {
		// the sea, with the sun lying on it in bars, and a road
		float d = 0.05 / (-y + 0.012);
		c = mix(vec3(0.06, 0.01, 0.16), vec3(0.65, 0.10, 0.42), exp(y * 7.0));
		float front = boom_uv.z * 0.035, away = -y;                                 // a blast rolls out to the horizon as a wave of light
		float swell = boom_uv.z > 0.01 && boom_uv.w > 0.0 ? exp(-pow((0.86 - away - front) * 14.0, 2.0)) * boom_uv.w : 0.0;
		c += vec3(0.2, 0.9, 1.0) * swell * 0.9;
		float wv = inoise(vec2(q.x * 6.0 * d + clock * 0.3, d * 10.0 - (clock * 1.2 + heat_t)));
		float path = smoothstep(0.62 + 0.4 * (-y), 0.0, abs(q.x)) ;
		c += vec3(1.0, 0.45, 0.35) * step(0.60, wv) * path * 0.8;
		c += vec3(0.1, 0.5, 0.9) * step(0.80, inoise(vec2(q.x * 4.0 * d - 9.0, d * 8.0 - clock))) * 0.25;
	}
	// palms on both sides, black
	for (int i = 0; i < 6; i++) {
		float fi = float(i);
		float sd = mod(fi, 2.0) < 0.5 ? -1.0 : 1.0;
		float k = fract(fi * 0.17 + (clock + heat_t * 1.5) * 0.035);       // going by
		float z = pow(k, 2.2);
		vec2 b = vec2(sd * (0.52 + z * 1.3), hor - z * 0.40);
		float sz = 0.10 + z * 0.85;
		vec2 p = (q - b) / sz;
		p.x -= 0.10 * p.y * p.y * -sd;
		float tr = step(abs(p.x), 0.028 * (1.3 - p.y * 0.6)) * step(0.0, p.y) * step(p.y, 0.86);
		vec2 t = p - vec2(0.0, 0.86);
		float an = atan(t.y, t.x);
		float lf = 0.0;
		float rr = length(t);
		float droop = t.y + rr * rr * 1.1;
		float a2 = atan(droop, t.x);
		float fr_ = abs(fract(a2 * 1.45 + 0.1) - 0.5);
		lf = step(rr, 0.46) * step(fr_, 0.20 * (1.0 - rr * 1.6) + 0.05) * step(0.5, fract(rr * 22.0) + 0.45);
		if (tr + lf > 0.0) c = vec3(0.012, 0.0, 0.03);
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
