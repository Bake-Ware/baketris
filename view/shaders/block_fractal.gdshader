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
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec3 vd = normalize(VIEW);
	vec2 par = vec2(vd.x, vd.y);
	vec3 k = col * (0.62 + 0.25 * fp.y);
	// a carpet with the middles cut out, and the middles of what is left, and so on: each hole deep
	vec2 p = fp + 0.5;
	float lev = 1.0;
	float glow_ = 0.0;
	for (int i = 0; i < 4; i++) {
		p = fract(p) * 3.0;
		vec2 id = floor(p);
		vec2 f = fract(p);
		if (id.x == 1.0 && id.y == 1.0) {
			vec2 in_ = f - par * 0.30 / lev;                   // seen into at an angle
			float wall = step(0.0, in_.x) * step(in_.x, 1.0) * step(0.0, in_.y) * step(in_.y, 1.0);
			float d = max(abs(in_.x - 0.5), abs(in_.y - 0.5)) * 2.0;
			vec3 deep = mix(col * 0.02, col * (0.5 + 0.5 * sin((clock * 1.5 + heat_t) - float(i) * 1.3 + sd)) * 0.55, smoothstep(0.3, 1.0, d));
			k = mix(col * 0.20, deep, wall);
			glow_ = smoothstep(0.80, 1.0, max(abs(f.x - 0.5), abs(f.y - 0.5)) * 2.0) * (1.0 / (1.0 + float(i) * 0.5));
			break;
		}
		lev *= 1.5;
	}
	k += mix(col, vec3(1.0), 0.45) * glow_ * (0.75 + 0.35 * heat * beat * 0.5);
	float l = 0.60 + 0.45 * clamp(dot(on, normalize(vec3(-0.4, 0.75, 0.55))), 0.0, 1.0);
	k *= l;
	k = mix(k, mix(col, vec3(1.0), 0.35), smoothstep(0.93, 1.0, edge) * 0.7);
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
