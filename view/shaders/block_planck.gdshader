shader_type spatial;
render_mode cull_back, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a a seed
varying flat float turn;
varying flat int kind;
varying vec3 op;
varying vec3 on;

void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	kind = bk_kind;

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
	vec2 p = fp * 2.0;
	float T = (clock * 3.0 + heat_t * 1.5) + sd;
	float n = float(kind) + 2.0;
	float an = atan(p.y, p.x), r = length(p);
	// a loop of string, in one of its ways of shaking
	float amp = 0.15 * sin(T * (0.6 + 0.12 * n));
	float R1 = 0.52 + amp * cos(an * n) + 0.05 * cos(an * n * 2.0 + T);
	float R2 = 0.52 - amp * cos(an * n + 0.6) + 0.04 * sin(an * (n + 1.0) - T * 0.7);
	float l1 = exp(-abs(r - R1) * 34.0), l2 = exp(-abs(r - R2) * 20.0);
	float halo = exp(-abs(r - R1) * 6.0);
	vec3 k = col * 0.10;
	float foam = inoise(uv * 9.0 + vec2(T * 0.15, -T * 0.1)) * inoise(uv * 23.0 - T * 0.12);
	k += col * foam * 0.55;
	k += mix(col, vec3(1.0, 0.92, 0.70), 0.70) * l1 * 1.15 + col * l2 * 0.55 + col * halo * 0.38;
	float rim = smoothstep(0.84, 0.99, edge);
	k += col * rim * 0.85;
	k *= abs(on.z) > 0.5 ? 1.0 : 0.55;
	EMI = k * (0.95 + 0.25 * heat * beat * 0.4);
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
