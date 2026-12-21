shader_type spatial;
render_mode fog_disabled;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
uniform vec3 base : source_color = vec3(0.08);
uniform vec3 glow : source_color = vec3(0.3, 0.6, 1.0);
uniform float metal = 0.7;
uniform float rough = 0.35;
uniform float lit = 0.4;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float edge_glow = 0.0;
	if (role != 0.0) {                          // a front, frayed, between one theme's and the other's
		float f = morph_r - distance(wp.xy, morph_c.xy) - 1.7 + (vnoise(wp.xy * 1.3) - 0.5) * 1.6;
		if (f * role < 0.0) discard;
		edge_glow = exp(-abs(f) * 3.0);
	}

	float n = fbm(wp.xy * 2.0 + wp.zz * 3.0);
	ALBEDO = base * (0.7 + 0.6 * n);
	METALLIC = metal;
	ROUGHNESS = rough + 0.2 * n;
	float run = pow(0.5 + 0.5 * sin(wp.y * 0.9 - (clock * 2.0 + heat_t * 3.0)), 6.0);
	vec3 g = mix(glow, vec3(1.0, 0.22, 0.04), armed);
	EMISSION = g * (lit * (0.25 + 0.5 * heat * 0.4 + 0.4 * beat * heat * 0.35) + run * heat * 0.22 + armed * (0.6 + 0.5 * sin(clock * 10.0))) + glow * edge_glow * 2.0;
}
