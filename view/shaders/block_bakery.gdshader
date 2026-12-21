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
// the icing runs on over a piece: its edge is only where the piece's is
vec3 icing(vec3 v) {
	v = block_top(v);
	if (join.x <= 0.0 || bk.y < 0.5 || v.z < 0.42) return v;
	vec3 a = abs(v), s = sign(v);
	bool x = a.x > 0.228 && bk_has(bk.y, v.x > 0.0 ? 8 : 4), y = a.y > 0.228 && bk_has(bk.y, v.y > 0.0 ? 1 : 2);
	if (x) a.x = 0.5;
	if (y) a.y = 0.5;
	float over = max(x ? 0.0 : a.x - 0.23, y ? 0.0 : a.y - 0.23);
	if (x || y) a.z = 0.425 + 0.22 * (0.23 + sqrt(max(0.0256 - over * over, 0.0)));
	return s * a;
}
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = COLOR.r > 0.5 ? icing(VERTEX) : block_join(VERTEX, bn);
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
	vec2 tq = face_uv(op + bk_org, on);
	float edge = block_edge(op);
	float ice = COLOR.r;
	float n = fbm(tq * 7.0);
	vec3 crumb = mix(vec3(0.42, 0.22, 0.09), vec3(0.80, 0.54, 0.26), smoothstep(0.25, 0.75, n));
	crumb = mix(crumb, vec3(0.30, 0.14, 0.05), smoothstep(0.75, 1.0, edge) * 0.55);
	crumb = mix(crumb, col * 0.7, 0.30);
	vec2 cell = floor(tq * 9.0);
	vec2 q = fract(tq * 9.0) - 0.5;
	float an = hash21(cell + 3.0) * 6.28;
	q = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * q;
	float spr = step(0.72, hash21(cell)) * smoothstep(0.15, 0.10, length(vec2(max(abs(q.x) - 0.22, 0.0), q.y)));
	vec3 sc = 0.5 + 0.5 * cos(6.2832 * (hash21(cell + 9.0) + vec3(0.0, 0.33, 0.67)));
	vec3 icing = mix(col, vec3(1.0), 0.06) * (0.92 + 0.10 * vnoise(tq * 3.0));
	icing = mix(icing, mix(sc, vec3(1.0), 0.35), spr);
	ALBEDO = mix(crumb, icing, ice);
	ROUGHNESS = mix(0.9, 0.22, ice);
	SPECULAR = mix(0.2, 0.6, ice);
	EMISSION = col * ice * (0.06 + 0.05 * heat + 0.06 * beat * heat * 0.4) + vec3(1.0, 0.35, 0.05) * (1.0 - ice) * heat * 0.03;
	// armed: the piece burns
	float a = armed * step(0.9, piece);
	if (a > 0.0) {
		float f = fbm(uv * 3.0 + vec2(sd, -clock * 3.0));
		vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), f) * (1.2 + 1.6 * pow(edge, 2.0)) * (0.8 + 0.3 * sin(clock * 14.0));
		EMISSION = mix(EMISSION, fire * 0.42, a * (0.45 + 0.45 * f));
		ALBEDO = mix(ALBEDO, vec3(0.25, 0.06, 0.02), a * 0.8);
	}
	EMISSION += col * piece * 0.10;
	EMISSION = mix(EMISSION, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = ALBEDO, emi = EMISSION;
	block_end(alb, emi, op, on);
	ALBEDO = alb;
	EMISSION = emi;
}
