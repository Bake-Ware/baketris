shader_type spatial;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float ring(vec2 p, vec2 c, float r, float w) { return smoothstep(w, w * 0.6, abs(length(p - c) - r)); }
void fragment() {
	vec2 p = wp.xy;
	float an = atan(p.y - 9.0, p.x), rr = length(p - vec2(0.0, 9.0));
	float rays = step(0.0, sin(an * 18.0));
	vec3 base = mix(vec3(0.07, 0.025, 0.16), vec3(0.11, 0.04, 0.24), rays);
	base = mix(base, vec3(0.02, 0.09, 0.22), smoothstep(8.0, 22.0, rr));
	float swoosh = smoothstep(0.25, 0.15, abs(sin(p.x * 0.35 + p.y * 0.16) * 3.0 - (p.y - 10.0) * 0.55));
	base = mix(base, vec3(0.42, 0.06, 0.12), swoosh * 0.7);
	vec3 e = vec3(0.0);
	vec3 cols[4] = {vec3(1.0, 0.25, 0.20), vec3(1.0, 0.80, 0.15), vec3(0.15, 0.80, 1.0), vec3(0.40, 1.0, 0.35)};
	for (int i = 0; i < 20; i++) {                                // lamps under the field, chasing
		float fi = float(i);
		float sx = mod(fi, 2.0) < 1.0 ? -1.0 : 1.0;
		vec2 c = vec2(sx * (8.6 + 2.2 * mod(fi * 0.5, 5.0) * 0.9 + sin(fi * 1.7)), -1.0 + fi * 1.15);
		float d = length(p - c);
		float on = step(0.5, fract((clock * 0.7 + heat_t * 0.9) - fi * 0.13)) * (0.35 + 0.35 * heat) + 0.18 + 0.25 * beat * heat * 0.4;
		float disc = smoothstep(0.52, 0.46, d);
		base = mix(base, cols[i % 4] * 0.5, disc);
		base = mix(base, vec3(0.9), ring(p, c, 0.56, 0.07));
		e += cols[i % 4] * (disc * 0.9 + exp(-d * 2.4) * 0.35) * on;
	}
	float calm = smoothstep(4.5, 8.0, abs(p.x));
	ALBEDO = base;
	ROUGHNESS = 0.16;
	SPECULAR = 0.6;
	EMISSION = e * (0.3 + 0.7 * calm) * 0.75;
	ALBEDO = shown(ALBEDO);
	EMISSION = shown(EMISSION);
}
