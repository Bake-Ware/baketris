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
	vec2 p = fp;
	float r = abs(on.z) > 0.5 ? block_spine(p) : length(p);   // two that meet are one: the dark runs on through
	float an = atan(p.y, p.x);
	float T = clock * 0.6 + heat_t * 0.5;
	// in each a small black sun, its corona in the piece's colour
	float sp = inoise((p + bk_org.xy) * 2.6 + vec2(0.0, T)) * 0.55 + inoise((p + bk_org.xy) * 7.0 - vec2(T, 0.0)) * 0.45;
	float R = bk.y > 0.5 ? 0.185 : 0.215;
	float cor = exp(-max(r - R, 0.0) * (7.5 - 4.0 * sp)) * smoothstep(R - 0.012, R + 0.008, r);
	float rim = exp(-abs(r - R) * 60.0);
	float face = step(0.8, max(abs(on.x), max(abs(on.y), abs(on.z))));
	vec3 k = col * cor * (0.80 + 0.30 * sp) + mix(col, vec3(1.0), 0.6) * rim * 0.7;
	float lip = smoothstep(0.80, 0.97, edge);
	k = mix(k, col * 0.75, lip * 0.85);
	k *= face * 0.75 + 0.25;
	EMI = k * (1.0 + 0.30 * heat * beat * 0.4);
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
