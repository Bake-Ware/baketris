shader_type spatial;
render_mode unshaded;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * 0.42;
	vec2 id = floor(p), f = fract(p) - 0.5;
	float e = smoothstep(0.49, 0.42, max(abs(f.x), abs(f.y)));
	float k = floor((clock * 1.6 + heat_t * 1.2));
	float h = hash21(id + k * 0.7);
	vec3 c = 0.5 + 0.5 * cos(6.2832 * (hash21(id) + k * 0.09 + vec3(0.0, 0.33, 0.67)));
	float lit = smoothstep(0.45, 0.6, h) * (0.35 + 0.22 * heat) + 0.07 + 0.25 * beat * (0.4 + 0.3 * heat) * step(0.5, h);
	float fade = exp(-max(0.0, -wp.z) * 0.035);
	ALBEDO = c * e * lit * fade * (0.5 + 0.7 * smoothstep(0.7, 0.0, length(f)));
	ALBEDO = shown(ALBEDO);
}
