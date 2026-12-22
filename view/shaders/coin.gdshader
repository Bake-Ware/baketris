shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
varying flat vec4 inst;
varying vec3 wn;
varying vec3 op;
void vertex() { inst = INSTANCE_CUSTOM; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); op = VERTEX; }
void fragment() {
	vec3 r = reflect(-normalize(VIEW), normalize(NORMAL));
	float gl = smoothstep(-0.5, 0.8, r.y + 0.3 * r.x + 0.2 * inst.a);
	vec3 gold = mix(vec3(0.30, 0.12, 0.012), vec3(1.0, 0.66, 0.14), gl);
	float e = length(op.xz);
	gold *= 0.75 + 0.35 * smoothstep(0.03, 0.0, abs(e - 0.36));
	float tw = pow(max(0.0, sin((clock + heat_t * 0.5) * (1.0 + inst.a) + inst.r * 60.0)), 24.0);
	ALBEDO = gold * 1.0 + vec3(1.0, 0.95, 0.8) * tw * (0.5 + 0.5 * heat * 0.4);
	ALBEDO = shown(ALBEDO);
}
