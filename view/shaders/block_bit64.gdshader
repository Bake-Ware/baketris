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
float txl(vec2 p, int k) {
	p = clamp(p, vec2(0.0), vec2(7.0)) - 3.5;
	float r = length(p), m = 0.0;
	vec2 g = abs(p);
	if (k == 0) m = step(g.x, 1.0) * step(g.y, 2.6);
	else if (k == 1) m = step(r, 2.6);
	else if (k == 2) m = step(g.x + g.y, 3.2);
	else if (k == 3) m = step(min(g.x, g.y), 0.6) * step(max(g.x, g.y), 2.6);
	else if (k == 4) m = step(max(g.x, g.y), 2.6) * step(1.4, max(g.x, g.y));
	else if (k == 5) m = step(p.y, 1.6) * step(g.x, (1.8 - p.y) * 0.75);
	else m = step(abs(g.x - g.y), 0.6) * step(g.x, 2.6);
	return m;
}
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
	// a small soft texture: eight by eight, smeared in threes of neighbours
	vec2 u = (fp + 0.5) * 8.0 - 0.5;
	vec2 i = floor(u), f = fract(u);
	float ta = txl(i, kind), tb = txl(i + vec2(1.0, 0.0), kind), tc = txl(i + vec2(0.0, 1.0), kind), td = txl(i + vec2(1.0, 1.0), kind);
	f = clamp((f - 0.5) * 1.7 + 0.5, 0.0, 1.0);       // (smeared, but not out of focus)
	float t = f.x + f.y < 1.0 ? ta + f.x * (tb - ta) + f.y * (tc - ta) : td + (1.0 - f.x) * (tc - td) + (1.0 - f.y) * (tb - td);
	if (!block_first() && abs(on.z) > 0.5) t = 0.0;      // its badge once, the rest plain
	vec3 k = mix(col * 0.72, mix(col, vec3(1.0), 0.62), t);
	float lm = 0.40 + 0.60 * clamp(dot(normalize(on), normalize(vec3(-0.35, 0.8, 0.5))), 0.0, 1.0);
	ALB = k * 0.35;
	EMI = k * lm * 0.62;
	// the shine: a picture of a sky and a ground wrapped round it by its normals
	vec3 vn = normalize(NORMAL);
	float sph = smoothstep(0.35, 0.55, vn.y + 0.25 * vn.x) * (0.5 + 0.5 * vn.z);
	EMI += vec3(0.75, 0.88, 1.0) * sph * 0.22;
	EMI += vec3(1.0) * pow(max(0.0, dot(vn, normalize(vec3(-0.45, 0.55, 0.7)))), 22.0) * 0.5;
	EMI += col * 0.12 * heat * beat;
	ROUGHNESS = 0.6;
	SPECULAR = 0.2;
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
