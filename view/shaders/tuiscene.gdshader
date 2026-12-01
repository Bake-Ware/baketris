shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "common.gdshaderinc"
// plain light and dark, for the pass to read off as characters
uniform vec3 col : source_color = vec3(0.3, 1.0, 0.5);
uniform float stripes = 0.0;
varying vec3 wn;
varying vec3 op;
void vertex() {
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	op = VERTEX;
}
void fragment() {
	float l = clamp(dot(normalize(wn), normalize(vec3(-0.4, 0.6, 0.7))), 0.0, 1.0);
	l = l * l * 0.95 + 0.04;
	if (stripes > 0.0) l *= 0.35 + 0.65 * step(0.5, fract(UV.x * stripes - TIME * 0.3 * (1.0 + heat)));
	ALBEDO = col * l * (0.9 + 0.35 * beat * heat * 0.4);
}
