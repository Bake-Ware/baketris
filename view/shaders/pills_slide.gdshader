shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// what the microscope sees, thrown on a round screen: a lit field with cells in it that drift, its rim of brass
uniform bool front = false;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float r = length(p), px = fwidth(p.x) * 1.3;
	vec3 c = vec3(0.0); float a = 0.0;
	if (!front) {
		c = mix(vec3(0.62, 0.92, 0.80), vec3(0.10, 0.42, 0.38), smoothstep(0.15, 0.95, r)) * (0.70 + 0.06 * heat * beat);
		vec2 q = p * 3.4 + vec2(clock * 0.05, sin(clock * 0.1));
		vec2 i0 = floor(q - 0.5);
		float d1 = 9.0, d2 = 9.0; float id = 0.0;
		for (int k = 0; k < 4; k++) {
			vec2 o = i0 + vec2(float(k & 1), float(k >> 1));
			float h = ihash(o);
			float d = length(q - o - 0.5 - 0.25 * vec2(sin(h * 40.0 + clock * 0.3), cos(h * 70.0 + clock * 0.25)));
			if (d < d1) { d2 = d1; d1 = d; id = h; } else d2 = min(d2, d);
		}
		float wall = smoothstep(0.10, 0.02, d2 - d1);
		c = mix(c, vec3(0.05, 0.36, 0.34), wall * 0.45);
		c = mix(c, vec3(0.75, 0.20, 0.42), smoothstep(0.14 + px * 3.0, 0.12, d1) * 0.38);
		c *= 1.0 - 0.25 * smoothstep(0.02, 0.0, min(abs(p.x), abs(p.y))) * step(r, 0.9);
		a = smoothstep(px, -px, r - 0.90);
	} else {
		float ring = abs(r - 0.93) - 0.065;
		a = smoothstep(px, -px, ring);
		float an = atan(p.y, p.x);
		c = vec3(0.62, 0.42, 0.16) * (0.30 + 0.75 * pow(0.5 + 0.5 * sin(an * 2.0 + 0.9), 2.0) + 0.6 * smoothstep(0.02, 0.0, abs(r - 0.955)));
		c *= 0.7 + 0.3 * step(0.25, fract(an / 6.2832 * 60.0)) + 0.3 * step(r, 0.92);
		float gl = smoothstep(0.03, 0.0, abs(length(p - vec2(0.10, -0.10)) - 0.86)) * smoothstep(0.2, 0.9, dot(p, vec2(-0.7, 0.7)));
		c = mix(c, vec3(1.0), gl * (1.0 - a)); a = max(a, gl * 0.5);
	}
	ALBEDO = shown(c); ALPHA = a;
}
