shader_type spatial;
render_mode unshaded;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float x = wp.x * 1.6 + sin(wp.y * 0.25 + clock * 0.6) * 0.3;
	float fold = 0.5 + 0.5 * sin(x * 3.0);
	float strip = hash21(vec2(floor(x * 6.0), 1.0));
	float gl = pow(max(0.0, sin(wp.y * 2.0 + strip * 60.0 + (clock * 2.0 + heat_t * 2.0))), 24.0);
	vec3 c = mix(vec3(0.10, 0.02, 0.16), vec3(0.30, 0.05, 0.34), fold);
	c = mix(c, c + vec3(0.25, 0.10, 0.02), heat / 4.0);
	float spots = 0.0;
	for (int i = 0; i < 5; i++) {                                 // the ball's light going round
		float a = (clock * 0.25 + heat_t * 0.2) + float(i) * 1.2566;
		vec2 q = wp.xy - vec2(sin(a) * 20.0, 11.0 + cos(a * 1.3 + float(i)) * 8.0);
		spots += exp(-dot(q, q) * 0.45);
	}
	ALBEDO = c * 0.6 + (0.6 + 0.4 * cos(vec3(0.0, 2.0, 4.0) + wp.x * 0.3 + clock)) * (gl * strip * 0.35 + spots * 0.30) * (0.6 + 0.35 * heat + 0.3 * beat);
	ALBEDO = shown(ALBEDO);
}
