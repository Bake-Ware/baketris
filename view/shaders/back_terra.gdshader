shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
uniform float drive = 0.0;
// Behind the terrarium: a wet window, out of focus, and the big leaves at the back of the glass.
float blade(vec2 p, vec2 at, float a, float l, float w) {
	p -= at;
	p = vec2(dot(p, vec2(cos(a), sin(a))), dot(p, vec2(-sin(a), cos(a))));
	float u = p.x / l;
	float h = w * sin(3.1416 * clamp(pow(clamp(u, 0.0, 1.0), 0.8), 0.0, 1.0));
	return smoothstep(0.35, -0.35, abs(p.y + 0.10 * p.x * u) - h) * step(0.0, u) * step(u, 1.0);
}
void fragment() {
	vec2 q = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);
	float y = (q.y + 2.0) / 25.0;
	vec3 c = mix(vec3(0.006, 0.034, 0.022), vec3(0.035, 0.150, 0.105), smoothstep(0.1, 1.0, y));
	// daylight from the upper left, in shafts
	vec2 s = q - vec2(-19.0, 27.0);
	float r = length(s), an = atan(s.x, -s.y);
	c += vec3(0.60, 0.78, 0.50) * exp(-r * 0.115) * 0.95;
	float sh = vnoise(vec2(an * 13.0 + clock * 0.05, 1.0)) * 0.6 + vnoise(vec2(an * 29.0 - clock * 0.07, 5.0)) * 0.4;
	c += vec3(0.55, 0.72, 0.38) * smoothstep(0.48, 0.85, sh) * exp(-r * 0.055) * 0.55;
	// the wood outside, in rounds of light
	for (int k = 0; k < 2; k++) {
		float fk = float(k), sz = 2.6 - fk * 1.0;
		vec2 p = q / sz + vec2(fk * 3.7, clock * 0.02 * (1.0 + fk)), i = floor(p);
		float h = ihash(i + fk * 17.0);
		vec2 f = p - i - 0.5 - 0.35 * (vec2(fract(h * 13.0), fract(h * 41.0)) - 0.5);
		float d = length(f) - 0.20 - 0.12 * fract(h * 5.0);
		float on_ = smoothstep(0.05, -0.02, d) * (0.65 + 0.35 * smoothstep(-0.12, 0.0, d)) * step(0.45, h);
		c += mix(vec3(0.30, 0.50, 0.18), vec3(0.55, 0.62, 0.30), fract(h * 9.0)) * on_ * 0.16 * smoothstep(0.1, 0.6, y) * (0.8 + 0.2 * sin(clock * 0.8 + h * 40.0));
	}
	// leaves at the back, soft
	float lf = 0.0, lf2 = 0.0;
	for (int k = 0; k < 7; k++) {
		float fk = float(k), sd = k < 4 ? -1.0 : 1.0, h = ihash(vec2(fk, 3.0));
		float sway = 0.05 * sin(clock * 0.5 + fk * 1.7);
		float a = 1.5708 + sd * (0.15 + 0.75 * h) + sway;
		vec2 at = vec2(sd * (12.0 + 7.0 * ihash(vec2(fk, 9.0))), -4.0 + 2.0 * h);
		float b = blade(q, at, a, 15.0 + 8.0 * ihash(vec2(fk, 5.0)), 1.1 + 0.8 * h);
		if (k % 2 == 0) lf = max(lf, b); else lf2 = max(lf2, b);
	}
	c = mix(c, vec3(0.020, 0.095, 0.045), lf2 * 0.70);
	c = mix(c, vec3(0.008, 0.050, 0.026), lf * 0.85);
	// night comes with OVERDRIVE, and what lives here lights itself
	vec3 nite = vec3(0.004, 0.030, 0.050) + vec3(0.0, 0.20, 0.16) * lf * (0.4 + 0.6 * beat) + vec3(0.02, 0.14, 0.20) * exp(-abs(q.y - 3.0) * 0.18);
	c = mix(c, nite, drive * 0.88);
	c *= 1.0 + 0.10 * heat;
	ALBEDO = shown(c);
}
