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
	VERTEX = COLOR.r > 0.5 ? block_top(VERTEX) : block_join(VERTEX, bn);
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
	vec3 n = normalize(NORMAL);
	vec3 vd = normalize(VIEW);
	float fr = pow(1.0 - clamp(dot(n, vd), 0.0, 1.0), 4.0);
	ALB = col * 0.82;
	ROUGHNESS = 0.16;
	SPECULAR = 0.5;
	float seam = smoothstep(0.90, 0.99, edge);
	ALB *= 1.0 - 0.55 * seam;
	float scuff = smoothstep(0.80, 0.92, vnoise(vec2(uv.x * 20.0 + uv.y * 8.0, uv.y * 3.0) + sd)) * 0.10;
	ALB += scuff;
	if (COLOR.r < 0.5 && abs(on.z) > 0.9) {                 // the studs' shadows on the face
		vec2 sq = abs(fp) - 0.245;
		float r0 = length(sq);
		vec2 so = vec2((fp.x > 0.0 ? sq.x : -sq.x) - 0.045, (fp.y > 0.0 ? sq.y : -sq.y) + 0.055);
		ALB *= 1.0 - 0.55 * smoothstep(0.20, 0.12, length(so)) - 0.25 * smoothstep(0.17, 0.135, r0);
	}
	if (COLOR.r > 0.5) ALB *= 0.72 + 0.5 * smoothstep(0.5, 0.95, abs(on.z) > 0.9 ? 1.0 : 0.4 + 0.5 * n.y);
	vec3 sky = mix(vec3(0.25, 0.24, 0.22), vec3(0.85, 0.92, 1.0), smoothstep(-0.2, 0.5, reflect(-vd, n).y));
	EMI = sky * (0.035 + 0.35 * fr) + col * (0.16 + 0.10 * heat * beat * 0.5);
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
