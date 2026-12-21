shader_type spatial;
render_mode cull_back, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"

uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a a seed
varying flat float turn;

varying vec3 op;
varying vec3 on;

void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	

	turn = morph_glow(MODEL_MATRIX[3].xyz);
	VERTEX = block_die(morph_shape(block_weld(VERTEX, op), MODEL_MATRIX[3].xyz), bn, CUSTOM0, inst.a, MODEL_MATRIX[3].xyz);
	NORMAL = bn;
	bk_light.a = CUSTOM1.x * dying;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));

}
void fragment() {
	vec3 col = inst.rgb;
	float sd = inst.a * 57.0;
	vec2 uv = face_uv(op, on);
	vec2 fp = face_xy(op, on);          // -0.5..0.5 on the face
	vec2 fq = face_xy(block_in(op), on);
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec3 n = normalize(NORMAL);
	vec3 vd = normalize(VIEW);
	float l = dot(normalize(on + vec3(0.0)), normalize(vec3(-0.45, 0.75, 0.55)));
	float s = fq.y * 0.55 - fq.x * 0.30 + l * 0.6;           // the shade line runs over the face itself
	vec3 k = s > 0.42 ? mix(col, vec3(1.0, 0.98, 0.85), 0.30) : s > 0.10 ? col * 0.86 : mix(col * 0.46, vec3(0.16, 0.08, 0.36), 0.28);
	vec2 hl = fp - vec2(-0.24, 0.26);
	float h = step(length(hl * vec2(0.8, 1.25)), 0.085) + step(length((fp - vec2(-0.08, 0.31)) * vec2(1.0, 1.2)), 0.035);
	k = mix(k, vec3(1.0), min(h, 1.0) * step(0.8, on.z) * (bk_has(bk.y, 4) || bk_has(bk.y, 1) ? 0.0 : 1.0));
	float ln = smoothstep(0.865, 0.885, edge);
	k = mix(k, col * 0.06, ln);
	float rim = step(0.74, edge) * step(edge, 0.80) * step(0.5, on.z) * (0.4 + 0.6 * beat) * heat * 0.33;
	k += vec3(1.0, 0.95, 0.6) * rim * 0.5;
	EMI = k;
	// armed: the piece burns
	float a = armed * step(0.9, piece);
	if (a > 0.0) {
		float f = fbm(uv * 3.0 + vec2(sd, -clock * 3.0));
		vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), f) * (1.2 + 1.6 * pow(edge, 2.0)) * (0.8 + 0.3 * sin(clock * 14.0));
		EMI = mix(EMI, fire * 0.42, a * (0.45 + 0.45 * f));
		ALB = mix(ALB, vec3(0.25, 0.06, 0.02), a * 0.8);
	}
	EMI += col * piece * 0.10;
	EMI = mix(EMI, inst.rgb * 1.6 + 0.35, turn * 0.8);
	block_end(ALB, EMI, op, on);
	ALBEDO = ALB + EMI;
}
