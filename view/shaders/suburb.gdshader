shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "common.gdshaderinc"
// houses, lawns and fences, leaning toward the sun
uniform vec3 col : source_color = vec3(0.9, 0.8, 0.7);
uniform vec3 col2 : source_color = vec3(0.5, 0.4, 0.5);
uniform int kind_ = 0;                 // 0 plain, 1 lawn, 2 windows
uniform float lean = 1.0;
varying vec3 wn;
varying vec3 wp;
varying vec3 op;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	op = VERTEX;
	float y = max(w.y + 3.0, 0.0);
	float T = clock * 0.7 + heat_t * 0.4;
	w.x -= (w.x - 14.0) * y * 0.012 * lean * (1.0 + 0.35 * heat);
	w.x += sin(w.y * 0.5 + w.z * 0.3 + T) * 0.05 * y * lean * (0.6 + 0.5 * heat);
	w.y += sin(w.x * 0.45 + T * 0.8 + w.z * 0.2) * (0.16 + 0.12 * heat + 0.12 * beat * heat * 0.4) * lean;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	wp = w;
	VERTEX = w;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	// lit the wrong way round: dark where it faces the sun
	float l = 0.55 + 0.45 * clamp(wn.y * 0.3 - wn.z * 0.1 + abs(wn.x) * 0.5, 0.0, 1.0) + 0.15 * wn.z;
	vec3 k = mix(col2, col, l);
	if (kind_ == 1) { float st = step(0.5, fract(wp.x * 0.22 + wp.z * 0.1)); k = mix(col, col2, st * 0.6) * (0.85 + 0.2 * ihash(floor(wp.xz * 6.0))); }
	if (kind_ == 2 && abs(wn.z) > 0.5) { k *= 0.96 + 0.06 * step(0.5, fract(op.y * 9.0)); }
	ALBEDO = mix(k, vec3(0.95, 0.60, 0.36), smoothstep(30.0, 80.0, -(VIEW_MATRIX * vec4(wp, 1.0)).z) * 0.7);
}
