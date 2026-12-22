shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "shown.gdshaderinc"
// a plain model, for the pass to draw
uniform float tone = 0.85;
uniform float rib = 0.0;
varying vec3 wn;
varying vec3 op;
void vertex() { wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); op = VERTEX; }
void fragment() {
	vec3 n = normalize(wn) * (FRONT_FACING ? 1.0 : -1.0);
	float l = clamp(dot(n, normalize(vec3(-0.5, 0.65, 0.5))), 0.0, 1.0);
	float e = dot(normalize(NORMAL), normalize(VIEW));
	float v = (0.22 + 0.78 * l) * tone;
	if (rib > 0.0) v *= 0.75 + 0.25 * step(0.16, abs(fract(op.x * rib) - 0.5));
	v *= smoothstep(0.02, 0.30, abs(e)) * 0.8 + 0.2;
	ALBEDO = vec3(0.80, 0.64, 0.42) * v * v;
	ALBEDO = shown(ALBEDO);
}
