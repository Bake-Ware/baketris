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
	vec2 fp = face_xy(op, on);          // -0.5..0.5 on the face
	vec2 fq = face_xy(block_in(op), on);
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec3 n = normalize(NORMAL);
	vec2 tx = fp + bk_org.xy;                                 // (the horizon runs on through a piece)
	vec3 vd = normalize(VIEW);
	vec3 r = reflect(-vd, n);
	vec2 par = vec2(tx.x, fq.y - fq.x * 0.35) * 0.55 + r.xy * 0.75;
	float h = par.y + 0.07 + 0.09 * sin(tx.x * 0.9 + tx.y * 1.9 + 0.6 * sin(tx.x * 1.7 - clock * 0.5)) + 0.03 * sin(tx.x * 3.0 + clock * 0.8);
	// the picture in chrome: sky down to white, a black horizon, the ground up from red
	vec3 sky = mix(mix(vec3(1.0, 0.97, 1.0), col, 0.25), col * 0.95, smoothstep(0.0, 0.20, h));
	sky = mix(sky, col * 0.34, smoothstep(0.35, 0.85, h));
	vec3 gnd = mix(col * 0.05, mix(col, vec3(1.0, 0.30, 0.55), 0.30), smoothstep(0.0, -0.50, h));
	vec3 k = h > 0.0 ? sky : gnd;
	k = mix(k, vec3(0.01, 0.0, 0.03), smoothstep(0.035, 0.0, abs(h + 0.02)));
	ALB = vec3(0.01);
	METALLIC = 0.0;
	ROUGHNESS = 0.3;
	EMI = k * 0.80;
	float rim = smoothstep(0.82, 0.97, edge);
	EMI += col * rim * (0.55 + 0.25 * heat * beat);
	// a star of light on a corner now and then
	vec2 s = fp - vec2(-0.30, 0.30);
	float one = bk_has(bk.y, 4) || bk_has(bk.y, 1) ? 0.0 : 1.0;
	float tw = pow(max(0.0, sin(clock * 1.3 + sd * 5.0)), 20.0);
	EMI += vec3(1.0) * tw * (0.006 / (abs(s.x) * abs(s.y) * 14.0 + 0.004) * exp(-length(s) * 9.0)) * 0.5 * step(0.8, on.z) * one;
	EMI += vec3(1.0, 0.85, 1.0) * smoothstep(0.03, 0.0, abs(fract(tx.x * 0.12 + tx.y * 0.08 - clock * 0.22) - 0.5)) * 0.5;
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
