shader_type spatial;
render_mode cull_back, fog_disabled;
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
	

	float t_ = (clock * 3.0 + heat_t * 2.0) + inst.a * 60.0;
	VERTEX *= 1.0 + 0.018 * sin(t_) * (0.4 + heat * 0.5);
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
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec3 n = normalize(NORMAL);
	float pf = COLOR.r;                                         // how far out of its shell
	float lump = ifbm(uv * 5.0 + sd + op.z * 3.0);
	vec3 cream = mix(vec3(1.0, 0.96, 0.82), mix(col, vec3(1.0, 0.95, 0.8), 0.18), 0.86);
	float ao = smoothstep(0.22, 0.52, length(op));
	vec3 k = cream * (0.55 + 0.45 * ao) * (0.82 + 0.32 * lump);
	k = mix(k, col * 0.55, smoothstep(0.62, 0.30, length(op)) * 0.8);
	float glaze = smoothstep(0.55, 0.75, ifbm(uv * 2.2 + sd * 3.0));                  // what is poured over it
	k = mix(k, col * 0.90, glaze * 0.65);
	float salt = step(0.955, ihash(floor(uv * 30.0) + sd)) * (1.0 - glaze);
	k += salt * 0.5;
	ALB = k * 0.82;
	ROUGHNESS = mix(0.75, 0.18, glaze);
	SPECULAR = 0.45;
	EMI = k * (0.27 + 0.06 * heat * beat * 0.5) + col * 0.07;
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
	ALBEDO = ALB;
	EMISSION = EMI;
}
