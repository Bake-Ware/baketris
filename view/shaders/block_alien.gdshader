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
	vec3 n = normalize(NORMAL), vd = normalize(VIEW);
	vec2 p = fp * 2.0;
	float T = clock * 0.8 + heat_t * 0.5;
	// a shell with lights under it
	float lump = ifbm(tq * 2.5);
	vec2 g = uv * (3.2 + 0.25 * float(kind));
	vec2 i = floor(g), f = fract(g);
	float a1 = 9.0, a2 = 9.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 cxy = vec2(float(x), float(y));
		vec2 h = vec2(ihash(i + cxy + sd), ihash(i + cxy + 37.0 + sd));
		float d = length(cxy + 0.25 + 0.5 * h - f);
		if (d < a1) { a2 = a1; a1 = d; id = i + cxy; } else if (d < a2) a2 = d;
	}
	float pore = smoothstep(0.34, 0.16, a1);
	float seam = smoothstep(0.10, 0.0, a2 - a1);
	float wave = 0.5 + 0.5 * sin(T * 2.0 - length(p) * 3.0 + ihash(id) * 2.0 + MODEL_MATRIX[3].x * 0.5 + MODEL_MATRIX[3].y * 0.4);
	vec3 irid = 0.5 + 0.5 * cos(6.2832 * (dot(n, vd) * 1.1 + lump * 0.4 + vec3(0.0, 0.33, 0.67)));
	vec3 shell = mix(col * 0.34, col * 0.70, lump);
	shell = mix(shell, shell * irid * 1.8, 0.40);
	ALB = shell * (1.0 - 0.5 * seam);
	ROUGHNESS = 0.22;
	SPECULAR = 0.6;
	METALLIC = 0.25;
	vec3 k = mix(col, vec3(1.0), 0.30) * pore * (0.35 + 0.75 * wave) + col * seam * 0.40;
	k += col * 0.20;
	k += irid * col * pow(1.0 - clamp(dot(n, vd), 0.0, 1.0), 2.0) * 0.5;
	EMI = k * (0.95 + 0.30 * heat * beat * 0.4) * 0.9;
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
