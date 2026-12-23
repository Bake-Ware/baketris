shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "laundry.gdshaderinc"
uniform int what = 0;             // 0 the wall, 1 the floor, 2 a clock, 3 a tube of light
uniform float danger = 0.0;
varying vec3 wp;
varying vec2 q;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; q = UV * 2.0 - 1.0; q.y = -q.y; }
void fragment() {
	vec3 c;
	float dim = 1.0 - 0.35 * mood.z - 0.55 * exp(-boom_ * 2.0) * step(0.5, fract(boom_ * 11.0));
	vec3 party = lc_hue(clock * 0.12 + wp.x * 0.02);
	if (what == 0) {
		vec2 g = wp.xy / vec2(2.2, 1.1);
		g.x += 0.5 * mod(floor(g.y), 2.0);
		vec2 id = floor(g), f = fract(g);
		float px = fwidth(wp.x) * 0.9;
		float e = min(min(f.x, 1.0 - f.x) * 2.0, min(f.y, 1.0 - f.y));
		bool band = id.y == 13.0 || id.y == 23.0;
		vec3 t = band ? vec3(0.02, 0.30, 0.30) : mix(vec3(0.50, 0.11, 0.18), vec3(0.58, 0.15, 0.22), hash21(id));
		c = t * (0.88 + 0.20 * hash21(id + 7.0));
		c += vec3(0.30, 0.22, 0.24) * smoothstep(0.07, 0.03, abs(e - 0.13)) * smoothstep(0.35, 0.9, f.y) * 0.5;       // a glaze that takes the light at its upper edge
		c += vec3(0.30) * smoothstep(0.08, 0.0, abs(f.x - 0.30 - f.y * 0.2)) * step(0.7, hash21(id + 3.0)) * 0.30;
		c = mix(c, vec3(0.14, 0.03, 0.07), smoothstep(0.05 + px, 0.03, e));
		c *= 0.34 + 0.80 * smoothstep(4.0, 25.0, wp.y);
		c *= 1.0 - 0.35 * smoothstep(12.0, 4.0, abs(wp.x));
		c += party * drive_ * 0.16 * (0.6 + 0.4 * beat);
	} else if (what == 1) {
		vec2 g = floor(wp.xz / 1.7);
		c = mix(vec3(0.72, 0.64, 0.58), vec3(0.02, 0.20, 0.22), mod(g.x + g.y, 2.0));
		c *= 0.38 + 0.16 * vnoise(wp.xz * 0.8);
		float m = abs(fract((abs(wp.x) - 5.05) / 5.5) - 0.5);                                  // the drums shine in it
		c += mix(vec3(0.20, 0.55, 0.70), party, drive_) * smoothstep(0.42, 0.10, m) * 0.25 * (0.8 + 0.2 * sin(wp.z * 9.0 + 4.0 * vnoise(wp.xz)));
	} else if (what == 2) {
		float r = length(q);
		if (r > 1.0) discard;
		c = mix(vec3(0.90, 0.85, 0.72), vec3(0.78, 0.07, 0.12), smoothstep(0.80, 0.82, r)) * (0.75 + 0.25 * q.y);
		float a = atan(q.x, q.y), tk = abs(fract(a / 6.28318 * 12.0 + 0.5) - 0.5);
		c = mix(c, vec3(0.04), smoothstep(0.02, 0.0, abs(r - 0.68) - 0.06) * smoothstep(0.09, 0.06, tk));
		float m = clock * 0.10 + heat_t * 0.12, h = m / 12.0;                                                  // time flies here
		c = mix(c, vec3(0.03), smoothstep(0.03, 0.0, lc_seg(q, vec2(0.0), vec2(sin(m), cos(m)) * 0.60) - 0.035));
		c = mix(c, vec3(0.03), smoothstep(0.03, 0.0, lc_seg(q, vec2(0.0), vec2(sin(h), cos(h)) * 0.38) - 0.055));
		float s = floor(clock) * 0.10472;
		c = mix(c, vec3(0.78, 0.07, 0.12), smoothstep(0.03, 0.0, lc_seg(q, vec2(0.0), vec2(sin(s), cos(s)) * 0.66) - 0.012));
	} else {
		c = mix(vec3(0.92, 1.0, 1.0), party * 0.8 + 0.4, drive_) * (1.15 + 0.10 * beat) * (0.96 + 0.04 * sin(clock * 50.0));
		c = mix(c, vec3(1.0, 0.25, 0.15), danger * 0.6 * (0.5 + 0.5 * sin(clock * 6.0)));
	}
	ALBEDO = shown(c * dim);
}
