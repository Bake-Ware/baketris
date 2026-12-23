shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
varying flat vec4 inst;
varying float what;
varying vec3 wn;
varying vec3 op;
void vertex() { inst = INSTANCE_CUSTOM; what = UV2.x; op = VERTEX; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {                 // something soft with ears
	vec3 n = normalize(wn);
	vec3 h = clamp(abs(fract(inst.x + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
	vec3 c = mix(h, vec3(1.0), 0.30);
	if (what > 0.25) c = what < 0.75 ? vec3(1.0, 0.94, 0.86) : vec3(0.02);
	c *= 0.28 + 0.75 * clamp(0.35 + 0.65 * n.y, 0.0, 1.0);
	c += vec3(1.0, 0.3, 0.8) * pow(1.0 - clamp(n.z, 0.0, 1.0), 2.0) * 0.22;
	c *= 0.85 + 0.15 * vnoise(op.xy * 14.0) + 0.10 * beat * heat * 0.4;
	ALBEDO = shown(c * 0.85);
}
