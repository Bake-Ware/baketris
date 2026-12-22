shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// a black hole, seen a little from above: the disc that falls into it, and the light bent up over it
uniform float flare = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float r = length(p);
	const float R = 0.235;
	float t = clock * 0.35 + heat_t * 0.12;
	// the disc: an ellipse, in front of it below and behind it above
	vec2 e = vec2(p.x, (p.y - p.x * 0.18) * 4.2);
	float er = length(e), ea = atan(e.y, e.x);
	float band = smoothstep(R * 1.25, R * 1.7, er) * smoothstep(0.97, 0.45, er);
	float str = 0.45 + 0.75 * fbm(vec2(er * 9.0 - t * 0.6, (ea + t * 1.7 / max(er, 0.2)) * 1.3));
	float dop = 1.0 - 0.55 * p.x / max(er, 0.1);                                   // brighter where it comes towards us
	vec3 hot = mix(vec3(1.0, 0.24, 0.05), vec3(1.0, 0.72, 0.42), smoothstep(0.85, 0.30, er));
	bool front = p.y - p.x * 0.18 < 0.0;
	vec3 c = hot * band * str * str * dop * 1.25;
	float hole = smoothstep(R, R * 0.965, r);
	// the light of the far side, bent round
	float ring = exp(-abs(r - R * 1.09) * 60.0) * 1.1 + exp(-abs(r - R * 1.34) * 24.0) * 0.50 * (0.6 + 0.4 * str);
	vec3 col = (front ? vec3(0.0) : c) * (1.0 - hole) + vec3(1.0, 0.62, 0.32) * ring * (1.0 - hole);
	if (front) col += c;
	col += vec3(0.55, 0.40, 1.0) * exp(-r * 4.5) * 0.10;
	col += vec3(0.8, 0.85, 1.0) * flare * (exp(-r * 5.0) * 2.0 + exp(-abs(p.x) * 30.0) * smoothstep(1.0, 0.1, abs(p.y)) * 1.2);
	float a = clamp(hole + band * 0.6 * str, 0.0, 1.0);
	float edge = smoothstep(1.0, 0.85, r);
	ALBEDO = col * edge * (1.0 + 0.12 * heat);
	ALPHA = a * edge;
	ALBEDO = shown(ALBEDO);
}
