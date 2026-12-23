shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// Much empty paper. A red disc; far mountains, each folded out of one sheet, paler the further; a lake of paper laid in long pleats.
// The mountains open and close a little with the music; a blast folds them anew.
uniform float boom_t = 99.0;
uniform float drive = 0.0;
uniform float folds = 0.0;       // counts the blasts: another landscape each time
vec3 ridge(float x, float no, float w) {                    // the height of a folded range: x on it; y which facet's side; z how near a crease
	float q = x / w, i = floor(q), f = q - i;
	float h0 = ihash(vec2(i, no + floor(folds) * 7.0)), h1 = ihash(vec2(i + 1.0, no + floor(folds) * 7.0));
	float k = fract(folds);
	if (k > 0.0) { h0 = mix(h0, ihash(vec2(i, no + floor(folds) * 7.0 + 7.0)), k); h1 = mix(h1, ihash(vec2(i + 1.0, no + floor(folds) * 7.0 + 7.0)), k); }
	h0 = mix(h0, mod(i, 2.0), 0.62); h1 = mix(h1, 1.0 - mod(i, 2.0), 0.62);
	return vec3(mix(h0, h1, f), h1 > h0 ? 1.0 : 0.0, min(f, 1.0 - f) * w);
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);
	float px = fwidth(p.x) * 1.1;
	float fib = vnoise(p * vec2(1.3, 9.0)) * 0.5 + vnoise(p * vec2(11.0, 2.0) + 5.0) * 0.5;
	vec3 c = mix(vec3(0.90, 0.80, 0.63), vec3(0.74, 0.77, 0.73), smoothstep(6.0, 26.0, p.y));
	c *= 0.96 + 0.07 * fib;
	c = mix(c, vec3(0.90, 0.70, 0.52), exp(-abs(p.y - 7.5) * 0.30) * 0.45);
	vec2 s = p - vec2(15.7, 16.6 - 1.6 * drive);
	float R = 2.35 + 0.05 * heat * beat + 0.9 * drive, r = length(s);
	c += vec3(0.30, 0.10, 0.04) * exp(-max(r - R, 0.0) * 0.55) * (0.35 + 0.15 * heat);
	vec3 red = vec3(0.70, 0.070, 0.045) * (0.90 + 0.12 * fib);
	red *= 0.88 + 0.18 * step(0.0, s.x * 0.5 + s.y);                                   // one fold through it
	c = mix(c, red, smoothstep(px, -px, r - R));
	float open = 0.06 * sin(clock * 0.5 + heat_t * 0.2) + 0.05 * beat * heat;
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		vec3 m = ridge(p.x + 40.0 + fi * 3.3, fi * 11.0, 4.6 - 0.45 * fi);
		float base = 8.6 - 2.15 * fi, hi = (4.9 - 0.65 * fi) * (1.0 + open * (1.0 - 0.15 * fi));
		float d = base + m.x * hi - p.y;
		if (d < -px) continue;
		vec3 a = mix(vec3(0.44, 0.52, 0.55), vec3(0.055, 0.115, 0.165), fi / 3.0);
		// facets: from each crease a second one runs down the side
		float q = fract((p.x + 40.0 + fi * 3.3) / (4.6 - 0.45 * fi));
		float side_ = m.y > 0.5 ? 1.0 - q : q;
		float low = smoothstep(-px, px, d - side_ * 5.0 - 0.2);
		float tone = (m.y > 0.5 ? 1.0 : 0.68) * mix(1.0, m.y > 0.5 ? 0.84 : 1.20, low);
		vec3 e = a * tone * (0.94 + 0.12 * fib);
		e += vec3(0.16, 0.15, 0.13) * (smoothstep(0.05 + px, 0.0, m.z) + smoothstep(0.05 + px, 0.0, abs(d - side_ * 5.0 - 0.2))) * (0.55 - 0.1 * fi);
		e = mix(e, vec3(0.90, 0.86, 0.76), smoothstep(0.09 + px, 0.03, d));                 // its white edge
		float snow = step(d, 1.05 + 0.5 * side_) * step(0.62, m.x) * step(fi, 1.5);
		e = mix(e, vec3(0.86, 0.85, 0.80) * tone, snow * 0.8);
		e = mix(e, vec3(0.80, 0.76, 0.68), smoothstep(0.5, 5.5, d) * (0.62 - 0.13 * fi));        // mist at its foot
		c = mix(c * (1.0 - 0.16 * smoothstep(-0.5, 0.0, -abs(d))), e, smoothstep(-px, px, d));
	}
	if (p.y < 1.3) {                                                                      // the lake, pleated
		float z = 1.0 / (0.42 - (p.y - 1.3) * 0.16);
		float w = z * 6.0 + 0.35 * sin(p.x * 0.45 * z + clock * 0.35) - clock * 0.10 - heat_t * 0.06;
		float f = fract(w);
		vec3 a = mix(vec3(0.13, 0.27, 0.33), vec3(0.34, 0.47, 0.49), step(0.62, f)) * (0.94 + 0.12 * fib);
		a += vec3(0.30, 0.28, 0.24) * smoothstep(0.05, 0.0, min(abs(f - 0.62), min(f, 1.0 - f))) * 0.6;
		a = mix(a, vec3(0.70, 0.12, 0.08), 0.55 * smoothstep(1.7, 0.4, abs(p.x - 15.7 + 0.5 * sin(w * 2.0))));        // the sun in it
		c = mix(c, a, smoothstep(1.3, 1.3 - px * 2.0, p.y));
	}
	if (boom_t < 1.6) c = mix(c, vec3(0.93, 0.89, 0.80), 0.55 * exp(-boom_t * 2.2));
	ALBEDO = shown(c * 0.96);
}
