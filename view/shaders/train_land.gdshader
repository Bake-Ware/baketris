shader_type spatial;
render_mode cull_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// the layout's ground: dyed sawdust, gravel, a road, ploughed fields; higher up plaster rock and snow
uniform float flat_ = 1.0;
uniform float snow = 9.0;
uniform float dim = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec2 p = wp.xz;
	float g = ihash(floor(p * 24.0) + floor(wp.y * 24.0) * 7.0);
	vec2 s2 = flat_ > 0.5 ? p : abs(wn.y) > 0.6 ? p : abs(wn.x) > 0.7 ? wp.zy : wp.xy;      // laid on from the side that sees it
	float n = fbm(p * 0.55 + wp.y * 0.3), m = vnoise(s2 * 3.1);
	vec3 grass = mix(vec3(0.035, 0.105, 0.018), vec3(0.17, 0.27, 0.045), clamp(n * 1.1 + 0.4 * (g - 0.5), 0.0, 1.0));
	vec3 c = grass * (0.70 + 0.5 * m);
	if (flat_ > 0.5) {
		vec2 f = p * vec2(0.20, 0.34);
		float id = ihash(floor(f) + 40.0);
		vec2 e = abs(fract(f) - 0.5);
		if (id > 0.62 && max(e.x, e.y) < 0.43 && p.y < -5.6) {
			float s = abs(fract((id > 0.8 ? p.x : p.y) * 2.6) - 0.5);
			c = mix(id > 0.8 ? vec3(0.17, 0.085, 0.035) : vec3(0.42, 0.30, 0.07), c, 0.15) * (0.60 + 0.9 * s) * (0.8 + 0.4 * g);
		}
		float rd = abs(p.x - 0.0 - 0.6 * sin(p.y * 0.5) + (p.x < 0.0 ? 17.6 : -15.4));
		if (rd < 0.62) { c = vec3(0.13, 0.12, 0.115) * (0.8 + 0.4 * g); if (rd < 0.045 && fract(p.y * 1.2) < 0.5) c = vec3(0.65, 0.60, 0.50); }
		else if (rd < 0.80) c = vec3(0.30, 0.25, 0.18) * (0.6 + 0.8 * g);
		// ballast, sleepers, rails of the near line
		float t = abs(p.y + 3.6);
		if (t < 0.85) {
			c = mix(vec3(0.085, 0.075, 0.066), vec3(0.24, 0.21, 0.18), g);
			if (t < 0.62 && abs(fract(p.x * 1.55) - 0.5) < 0.22) c = vec3(0.10, 0.045, 0.020) * (0.8 + 0.5 * m);
			if (abs(t - 0.38) < 0.045) c = vec3(0.62, 0.58, 0.54);
		}
	} else {
		float up = wn.y;
		// plaster, trowelled in ledges and dry-brushed: dark in the cracks, pale on the edges
		vec2 r = s2 + 0.35 * vec2(vnoise(s2 * 1.3), vnoise(s2 * 1.3 + 7.0));
		float ld = r.y * 1.5 + 0.9 * vnoise(vec2(r.x * 0.45, r.y * 0.3)), lf = fract(ld);
		float cr = abs(vnoise(r * vec2(2.1, 1.1) + 3.0) - 0.5);
		vec3 rock = mix(vec3(0.085, 0.070, 0.066), vec3(0.27, 0.215, 0.17), 0.25 + 0.55 * lf + 0.30 * (m - 0.5));
		rock *= mix(0.42, 1.0, smoothstep(0.0, 0.055, cr)) * mix(0.5, 1.0, smoothstep(0.0, 0.10, lf));
		rock = mix(rock, vec3(0.50, 0.43, 0.35), 0.55 * smoothstep(0.86, 0.96, lf) * smoothstep(0.35, 0.65, vnoise(s2 * 5.0)));
		c = mix(rock, c, smoothstep(0.42, 0.66, up + 0.25 * (n - 0.5)) );
		c = mix(c, vec3(0.80, 0.83, 0.88) * (0.85 + 0.15 * g), smoothstep(snow - 0.8, snow + 0.8, wp.y + 1.8 * (m - 0.5) + 1.4 * up));
	}
	c *= mix(vec3(1.0), vec3(0.14, 0.16, 0.32), dim);
	if (flat_ > 0.5) {                                                  // what falls out of the windows, the signals' red, the platform's lamps
		float lit = 0.0;
		lit += exp(-length((p - vec2(-13.4, -5.0)) * vec2(0.8, 1.0)) * 0.9) + exp(-length((p - vec2(-7.2, -4.8)) * vec2(0.8, 1.0)) * 0.9);
		lit += exp(-length((p - vec2(12.8, -5.4)) * vec2(0.8, 1.0)) * 0.9) + exp(-length((p - vec2(8.6, -4.2)) * vec2(0.45, 1.0)) * 0.8) + exp(-length((p - vec2(18.6, -4.2)) * vec2(0.8, 1.0)) * 0.9);
		c += vec3(0.55, 0.22, 0.045) * lit * dim * (0.6 + 0.6 * g);
	}
	ALBEDO = shown(c);
	ROUGHNESS = 0.95;
	EMISSION = shown(c * 0.10);
}
