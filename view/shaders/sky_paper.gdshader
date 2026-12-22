shader_type sky;
#include "shown.gdshaderinc"
global uniform float clock;
global uniform float heat_t;
global uniform float heat;
global uniform float beat;
float h21(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
void sky() {
	vec2 p = EYEDIR.xy / (abs(EYEDIR.z) + 0.15);
	float k = heat / 3.0;
	vec3 a = mix(vec3(0.93, 0.83, 0.66), vec3(0.95, 0.55, 0.30), k);
	vec3 b = mix(vec3(0.55, 0.72, 0.72), vec3(0.55, 0.22, 0.30), k);
	float band = floor(clamp(p.y * 1.3 + 0.35, 0.0, 1.0) * 7.0 + 0.3 * sin(p.x * 4.0)) / 7.0;      // torn strips
	vec3 col = mix(a, b, band);
	vec2 sp = p - vec2(0.0, 0.30);
	float r = length(sp), an = atan(sp.y, sp.x);
	float ray = step(0.0, sin(an * 24.0 + clock * 0.08 + heat_t * 0.083));
	col = mix(col, mix(col, vec3(0.97, 0.80, 0.45), 0.55), ray * smoothstep(0.9, 0.2, r) * (0.25 + 0.5 * k));
	float sunr = 0.26 + 0.03 * heat + 0.012 * beat * heat;
	col = mix(col, vec3(0.30, 0.12, 0.08), smoothstep(sunr + 0.03, sunr - 0.01, length(sp + vec2(-0.010, 0.014))) * 0.35);
	col = mix(col, mix(vec3(0.90, 0.36, 0.18), vec3(0.88, 0.14, 0.10), k), smoothstep(sunr, sunr - 0.006, r));
	col *= 0.94 + 0.06 * h21(floor(EYEDIR.xy * 700.0));
	COLOR = col * 0.72;
	COLOR = shown(COLOR);
}
