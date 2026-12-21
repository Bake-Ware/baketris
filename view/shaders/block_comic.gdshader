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
	vec2 fq = face_xy(block_in(op), on);
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec3 n = normalize(on);
	float l = dot(n, normalize(vec3(-0.5, 0.7, 0.6)));
	float bl = smoothstep(0.30, 0.34, l) * 0.35 + 0.65;
	vec3 k = col * bl;
	// a shine as inked: two strokes
	vec2 s = fp;
	float st = smoothstep(0.02, 0.0, abs(s.x + s.y * 0.0 + 0.28) - 0.045) * step(abs(s.y - 0.12), 0.18);
	st = max(st, smoothstep(0.02, 0.0, abs(s.x + 0.28) - 0.045) * step(abs(s.y + 0.17), 0.04));
	st = max(st, smoothstep(0.02, 0.0, abs(s.y - 0.30) - 0.04) * step(abs(s.x + 0.10), 0.14));
	st *= bk_has(bk.y, 4) || bk_has(bk.y, 1) ? 0.0 : 1.0;                // (once, at its upper left)
	k = mix(k, vec3(1.0), st * step(0.8, abs(on.z)));
	// the shade side: dots of the darker ink
	float sh_ = smoothstep(-0.1, 0.55, fq.x * 0.8 - fq.y * 0.9);
	vec2 dq = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * ((s + bk_org.xy) * 7.5);
	float dt = step(length(fract(dq) - 0.5), 0.52 * sh_);
	k = mix(k, col * 0.42, dt * 0.8);
	// the line round it
	float ln = smoothstep(0.800, 0.835, edge);
	k = mix(k, vec3(0.008, 0.006, 0.012), ln);
	if (kind == 2 || kind == 5) k *= 1.0;
	EMI = k * (abs(on.z) > 0.5 ? 1.0 : 0.55);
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
