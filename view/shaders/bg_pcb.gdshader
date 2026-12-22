shader_type spatial;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xy * 0.9;
	vec2 id = floor(p), f = fract(p) - 0.5;
	float h = hash21(id);
	float tr = 1.0, along = 0.0;
	if (h < 0.34) { tr = abs(f.x); along = p.y; }
	else if (h < 0.62) { tr = abs(f.y); along = p.x; }
	else if (h < 0.80) { vec2 q = f - vec2(0.5); tr = abs(length(q) - 0.5); along = atan(q.y, q.x) * 0.6 + id.x; }
	else { vec2 q = f + vec2(0.5); tr = abs(length(q) - 0.5); along = atan(q.y, q.x) * 0.6 + id.y; }
	float line = smoothstep(0.085, 0.06, tr);
	float pad = h > 0.93 ? smoothstep(0.26, 0.23, length(f)) - smoothstep(0.12, 0.10, length(f)) : 0.0;
	float n = vnoise(wp.xy * 9.0);
	vec3 mask = vec3(0.005, 0.045, 0.020) * (0.7 + 0.4 * n);
	vec3 col = mix(mask, vec3(0.012, 0.10, 0.045), line);
	col = mix(col, vec3(0.65, 0.48, 0.18), pad);
	float lane = hash21(h < 0.34 ? vec2(id.x, 1.0) : vec2(2.0, id.y));
	float run = pow(fract(along * 0.12 - (clock + heat_t * 0.8) * (0.25 + 0.4 * lane) + lane), 14.0);
	vec3 pc = mix(vec3(0.2, 1.0, 0.45), vec3(1.0, 0.35, 0.08), clamp(heat / 3.0 - 0.1 + lane * 0.2, 0.0, 1.0));
	ALBEDO = col;
	METALLIC = pad * 0.8;
	ROUGHNESS = 0.35;
	float calm = smoothstep(4.0, 9.0, abs(wp.x));
	EMISSION = pc * line * run * step(0.45, lane) * (0.8 + 0.6 * heat) * (0.25 + 0.75 * calm) + pc * 0.012 * heat * beat;
	ALBEDO = shown(ALBEDO);
	EMISSION = shown(EMISSION);
}
