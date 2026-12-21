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
varying float vl;
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	kind = bk_kind;

	vec3 wn = normalize(NORMAL);
	vl = 0.35 + 0.75 * clamp(dot(wn, normalize(vec3(-0.5, 0.8, 0.6))), 0.0, 1.0) + 0.15 * wn.z;
	turn = morph_glow(MODEL_MATRIX[3].xyz);
	VERTEX = block_die(morph_shape(block_weld(VERTEX, op), MODEL_MATRIX[3].xyz), bn, CUSTOM0, inst.a, MODEL_MATRIX[3].xyz);
	NORMAL = bn;
	bk_light.a = CUSTOM1.x * dying;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));

	// corners to whole places on the screen, as a machine without fractions has them
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 gr = vec2(230.0, 144.0);
	p.xy = floor(p.xy / p.w * gr + 0.5) / gr * p.w;
	POSITION = p;
}
void fragment() {
	vec3 col = inst.rgb;
	float sd = inst.a * 57.0;
	vec2 uv = face_uv(op, on);
	vec2 fp = face_xy(op, on);          // -0.5..0.5 on the face
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec2 tx = floor((fp + 0.5) * 8.0);                   // a texture of 8 by 8, stretched
	float n = ihash(tx + floor(sd) * 8.0);
	float rim = step(max(abs(tx.x - 3.5), abs(tx.y - 3.5)), 2.6);
	vec2 g = tx - 3.5;
	float e = 0.0;
	if (kind == 0) e = step(abs(g.x), 0.6);
	else if (kind == 1) e = step(max(abs(g.x), abs(g.y)), 1.2);
	else if (kind == 2) e = step(abs(g.y), 0.6) + step(abs(g.x), 0.6) * step(g.y, 0.6);
	else if (kind == 3) e = step(abs(g.x + g.y), 0.6);
	else if (kind == 4) e = step(abs(g.x - g.y), 0.6);
	else if (kind == 5) e = step(g.x, -0.4) * step(-1.6, g.x) + step(abs(g.y + 1.0), 0.6);
	else e = step(0.4, g.x) * step(g.x, 1.6) + step(abs(g.y + 1.0), 0.6);
	vec3 k = mix(col * 0.42, col * 0.9, rim) * (0.72 + 0.42 * n);
	k = mix(k, mix(col, vec3(1.0, 0.95, 0.8), 0.6), min(e, 1.0) * rim * 0.8);
	ALB = k * vl * 0.75;
	EMI = k * vl * (0.40 + 0.10 * heat * beat);
	float sh = pow(max(0.0, 1.0 - abs(dot(normalize(on), vec3(0.0, 0.0, 1.0)))), 1.5);
	EMI += vec3(0.10, 0.18, 0.25) * sh * 0.35;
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
