shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
uniform float drive = 0.0;
uniform float bark = 0.0;         // 1: a branch, moss on its upper side
uniform vec3 mist : source_color = vec3(0.16, 0.38, 0.28);
varying vec3 wp;
varying vec3 wn;
// The ground of it: moss in cushions, three greens and a rusty one, dew on them.
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 n = normalize(wn);
	vec2 p = bark > 0.5 ? vec2(wp.x * 0.9 + wp.z, wp.y * 1.1 - wp.z) * 1.4 : vec2(wp.x, wp.y * 1.15 - wp.z * 0.62);
	float px = fwidth(p.x) + fwidth(p.y);
	vec2 q = p * 0.95 + (vec2(vnoise(p * 1.7), vnoise(p * 1.7 + 19.0)) - 0.5) * 0.8, qi = floor(q), f = q - qi;
	float a = 9.0, b = 9.0, id = 0.0; vec2 av = vec2(0.0);
	vec2 o0 = floor(f - 0.5);
	for (int k = 0; k < 4; k++) {
		vec2 o = o0 + vec2(float(k & 1), float(k >> 1));
		float h = ihash(qi + o);
		vec2 e = f - (o + 0.5 + 0.28 * vec2(sin(h * 40.0), cos(h * 71.0)));
		float d = dot(e, e);
		if (d < a) { b = a; a = d; av = e; id = h; } else b = min(b, d);
	}
	float gap = sqrt(b) - sqrt(a), dm = smoothstep(0.0, 0.45, gap);
	float fine = 1.0 - smoothstep(0.10, 0.22, px);
	float felt = mix(0.5, vnoise(p * 9.0) * 0.55 + vnoise(p * 21.0) * 0.45, fine);
	vec3 base = id < 0.35 ? vec3(0.20, 0.42, 0.055) : id < 0.70 ? vec3(0.075, 0.30, 0.075) : id < 0.90 ? vec3(0.38, 0.50, 0.075) : vec3(0.42, 0.20, 0.06);
	vec3 c = mix(base * 0.18, base, dm * (0.40 + 0.75 * felt));
	c = mix(c, vec3(0.70, 0.86, 0.28), smoothstep(0.62, 0.95, felt * dm + 0.10 * n.y) * 0.45);
	if (bark > 0.5) {
		float up = smoothstep(0.05, 0.55, n.y + (vnoise(p * 1.5) - 0.5) * 0.9);
		float gr = vnoise(vec2(wp.x * 0.7 + wp.y * 0.7, (wp.y - wp.x) * 6.0));
		c = mix(mix(vec3(0.035, 0.020, 0.012), vec3(0.17, 0.10, 0.055), gr), c, up);
		dm *= up;
	}
	n = normalize(n + vec3(av.x, av.y, 0.0) * 1.3);
	float lam = clamp(dot(n, normalize(vec3(-0.50, 0.78, 0.38))), 0.0, 1.0);
	vec3 lit = c * (vec3(0.20, 0.30, 0.28) + vec3(1.05, 1.0, 0.70) * lam);
	lit += vec3(0.50, 0.75, 0.20) * pow(1.0 - clamp(n.z, 0.0, 1.0), 2.0) * 0.10 * dm;
	// dew
	vec2 g = p * 2.6, gi = floor(g); float gh = ihash(gi + 40.0);
	vec2 gf = g - gi - 0.5 - 0.5 * (vec2(fract(gh * 13.0), fract(gh * 37.0)) - 0.5);
	lit += vec3(0.9, 1.0, 0.9) * smoothstep(0.10 + px, 0.03, length(gf)) * step(gh, 0.30) * fine * (0.5 + 0.5 * pow(0.5001 + 0.5 * sin(clock * 1.7 + gh * 90.0), 4.0));
	// when it lights itself: waves that run out from the well on the beat
	float w = pow(0.5001 + 0.5 * sin(length(wp.xy - vec2(0.0, 6.0)) * 0.55 - (clock * 2.6 + heat_t * 0.9)), 6.0);
	vec3 glow = mix(vec3(0.05, 0.95, 0.75), vec3(0.55, 1.0, 0.15), id) * (0.03 + 0.10 * felt + w * (0.55 * felt + 0.25 * (1.0 - dm)));
	lit = mix(lit, c * vec3(0.05, 0.12, 0.17) + glow, drive * 0.92);
	float far = smoothstep(-8.0, -26.0, wp.z);
	lit = mix(lit, mix(lin(mist), vec3(0.01, 0.10, 0.12), drive) * (0.7 + 0.03 * wp.y), far * 0.80);
	lit *= mix(0.45, 1.0, smoothstep(-4.5, 0.5, wp.y));
	ALBEDO = shown(lit);
}
