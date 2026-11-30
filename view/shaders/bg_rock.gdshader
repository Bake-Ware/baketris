shader_type spatial;
#include "common.gdshaderinc"
uniform vec3 under : source_color = vec3(1.0, 0.28, 0.05);
uniform float glow_h = 5.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = fbm(wp.xy * 0.9 + wp.z);
	ALBEDO = vec3(0.06, 0.05, 0.048) * (0.5 + n);
	ROUGHNESS = 0.9;
	float low = exp(-max(0.0, wp.y + 1.0) / glow_h);
	float seam = 1.0 - smoothstep(0.0, 0.035, abs(fbm(wp.xy * 0.4 + wp.zz * 0.3) - 0.5));
	EMISSION = under * (low * 0.25 * (1.0 + 0.4 * heat) + seam * (0.06 + 0.10 * heat) * (0.7 + 0.5 * beat));
}
