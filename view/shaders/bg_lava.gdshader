shader_type spatial;
render_mode unshaded;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
uniform vec2 dir = vec2(0.0, 0.35);
uniform float scale = 0.35;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = (abs(dir.x) > 0.5 ? wp.xy : wp.xz) * scale;
	float spd = clock * 0.25 + heat_t * 0.22;
	p += (abs(dir.x) > 0.5 ? vec2(0.0, spd * 2.0) : vec2(spd * 0.4, spd));
	float a = fbm(p + fbm(p * 1.7 + spd * 0.5) * 1.5);
	float crust = smoothstep(0.42, 0.60 - heat * 0.02, a);
	vec3 hot = mix(vec3(1.0, 0.20, 0.02), vec3(1.0, 0.75, 0.25), smoothstep(0.3, 0.05, a)) * (1.5 + 0.35 * heat + 0.3 * beat);
	vec3 col = mix(hot, vec3(0.035, 0.014, 0.010), crust);
	float fade = exp(-max(0.0, -wp.z - 6.0) * 0.035);
	ALBEDO = col * fade;
	ALBEDO = shown(ALBEDO);
}
