shader_type spatial;
render_mode cull_back, fog_disabled;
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
	vec2 tq = face_uv(op + bk_org, on);
	vec2 fp = face_xy(op, on);          // -0.5..0.5 on the face
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec2 p = fp + 0.5;
	vec2 w = fract(p * 3.0) - 0.5;
	vec2 id = floor(p * 3.0);
	float win = step(abs(w.x), 0.33) * step(abs(w.y), 0.35);
	float lit = step(0.16, ihash(id + floor(sd * 13.0)));
	float con = ifbm(tq * 6.0);
	vec3 stone = mix(col * 0.55, vec3(0.30, 0.28, 0.27), 0.28) * (0.62 + 0.6 * con);
	float crack = smoothstep(0.035, 0.0, abs(inoise(tq * 3.0 + 3.0 * 3.7) - 0.5)) * step(0.62, inoise(tq * 1.1));
	stone *= 1.0 - 0.7 * crack;
	float face = step(0.8, max(abs(on.x), abs(on.z)));
	vec3 glass = col * (0.55 + 0.5 * p.y) + 0.10;
	float bl = step(abs(w.y - 0.16 * ihash(id + 9.0)), 0.02);
	vec3 gl = mix(glass * 0.16, glass * 1.25, lit);
	gl *= 1.0 - 0.35 * step(0.0, w.y - 0.35 + 0.6 * ihash(id + sd));       // a blind part way down
	ALB = mix(stone, vec3(0.02), win * face);
	ROUGHNESS = mix(0.85, 0.12, win * face);
	EMI = gl * win * face * (0.85 + 0.15 * sin(clock * 9.0 + ihash(id) * 60.0) * step(0.8, ihash(id + 4.0))) * (1.0 + 0.25 * heat * beat * 0.4);
	EMI += col * 0.10 * smoothstep(0.86, 1.0, edge);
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
