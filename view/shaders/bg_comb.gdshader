shader_type spatial;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
varying flat vec4 inst;
varying vec3 on;
varying vec3 op;
void vertex() { inst = INSTANCE_CUSTOM; on = NORMAL; op = VERTEX; VERTEX.z += inst.x * 1.2 + sin((clock * 0.8 + heat_t) + inst.y * 20.0) * 0.06 * (1.0 + heat); }
void fragment() {
	float n = fbm(op.xy * 3.0 + inst.y * 20.0);
	float lit = step(0.52, inst.z);
	vec3 wax = mix(vec3(0.30, 0.16, 0.03), vec3(0.62, 0.38, 0.09), n);
	float r = length(op.xy);
	float top = step(0.5, on.z);
	float cell = smoothstep(0.80, 0.70, r) * top;
	vec3 honey = mix(vec3(0.75, 0.30, 0.02), vec3(1.0, 0.66, 0.12), n);
	ALBEDO = mix(wax, honey * 0.6, cell * lit);
	ALBEDO = mix(ALBEDO, vec3(0.05, 0.025, 0.005), cell * (1.0 - lit) * 0.85);
	ROUGHNESS = mix(0.7, 0.08, cell * lit);
	float pulse = 0.5 + 0.5 * sin((clock * 1.2 + heat_t) + inst.y * 30.0);
	EMISSION = mix(honey, vec3(1.0, 0.25, 0.02), heat / 5.0) * cell * lit * (0.10 + 0.14 * heat * pulse + 0.12 * beat * heat * 0.4);
	ALBEDO = shown(ALBEDO);
	EMISSION = shown(EMISSION);
}
