shader_type spatial;
render_mode fog_disabled;
#include "common.gdshaderinc"
// a town at night: every instance a building
uniform vec3 haze : source_color = vec3(0.16, 0.07, 0.06);
varying flat vec4 inst;
varying vec3 op;
varying vec3 wp;
varying flat vec3 sc;
varying vec3 on;
varying float dep;
void vertex() {
	inst = INSTANCE_CUSTOM;
	sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	op = VERTEX * sc;
	on = NORMAL;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dep = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() {
	vec2 u = abs(on.z) > 0.5 ? op.xy : op.zy;
	float wall = step(abs(on.y), 0.5);
	vec2 g = u * vec2(1.6, 1.35);
	vec2 id = floor(g) + floor(inst.a * 100.0) * 7.0;
	vec2 f = fract(g) - 0.5;
	float win = step(abs(f.x), 0.28) * step(abs(f.y), 0.30) * wall;
	float h = ihash(id);
	float on_ = step(0.62 - 0.10 * heat, fract(h + floor(clock * 0.2 + h * 9.0) * 0.17));
	vec3 base = mix(vec3(0.035, 0.032, 0.04), vec3(0.07, 0.06, 0.06), inst.r);
	vec3 lamp = mix(vec3(1.0, 0.72, 0.30), vec3(0.65, 0.85, 1.0), step(0.8, fract(h * 7.0)));
	ALBEDO = base * (1.0 - win);
	ROUGHNESS = 0.8;
	float fire = smoothstep(3.0, -2.0, wp.y) ;
	EMISSION = lamp * win * on_ * 0.8 + vec3(0.9, 0.25, 0.05) * fire * 0.05 * (1.0 + heat);
	EMISSION = mix(EMISSION, haze, smoothstep(26.0, 75.0, dep) * 0.85);
}
