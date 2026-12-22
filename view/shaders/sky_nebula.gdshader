shader_type sky;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// (the noise out of its texture: four hashes a time were most of what the sky cost)
float h21(vec2 p) { return ihash(p); }
float vn(vec2 p) { return vnoise(p); }
float fb(vec2 p) { return fbm(p); }
void sky() {
	vec2 p = EYEDIR.xy / (abs(EYEDIR.z) + 0.25);
	vec2 q = vec2(p.x * 0.9 + p.y * 0.35, p.y * 1.4 - p.x * 0.25);
	float t = clock * 0.012 + heat_t * 0.012;
	float a = fb(q * 1.6 + fb(q * 2.2 + t) * 1.2 + t);
	float b = fb(q * 2.4 - t * 1.4 + 9.0);
	float band = exp(-(q.y - 0.15) * (q.y - 0.15) * 2.9);
	vec3 col = vec3(0.006, 0.005, 0.02);
	col += vec3(0.42, 0.10, 0.62) * smoothstep(0.40, 0.85, a) * band * (0.62 + 0.12 * heat);
	col += vec3(0.05, 0.32, 0.62) * smoothstep(0.45, 0.85, b) * band * (0.5 + 0.10 * heat);
	col += vec3(1.0, 0.32, 0.22) * smoothstep(0.62, 0.95, a * b * 2.4) * band * (0.15 + 0.20 * heat + 0.08 * beat * heat);
	for (int k = 0; k < 2; k++) {
		vec2 sp = p * (70.0 + 50.0 * float(k));
		float s = h21(floor(sp) + float(k) * 7.0);
		col += vec3(0.9, 0.92, 1.0) * step(0.972, s) * smoothstep(0.35, 0.05, length(fract(sp) - 0.5)) * (0.4 + 0.6 * sin(clock * 1.5 + s * 600.0) * sin(s * 99.0));
	}
	COLOR = max(col, vec3(0.0));
	COLOR = shown(COLOR);
}
