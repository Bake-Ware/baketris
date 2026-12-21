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
	VERTEX = COLOR.r > 0.5 ? (block_first() ? block_top(VERTEX) : vec3(0.0)) : block_join(VERTEX, bn);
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
	vec2 p = fp * 2.0;
	float rib = COLOR.r;
	vec3 paper = col * 0.80;
	vec3 lite = mix(col, vec3(1.0, 0.97, 0.90), 0.72);
	vec2 pq = p + bk_org.xy * 2.0;                             // (one sheet of paper round the whole of it)
	vec2 g = pq * 2.4;
	vec2 gi = floor(g), gf = fract(g) - 0.5;
	float d = 9.0;
	if (kind == 0) d = abs(fract(pq.x * 2.2 + pq.y * 2.2) - 0.5) - 0.16;                               // stripes
	else if (kind == 1) { float an = atan(gf.y, gf.x), r = length(gf); d = r - 0.10 - 0.16 * pow(abs(cos(an * 3.0)), 4.0); d = min(d, abs(r - 0.24) - 0.01 + step(0.25, abs(cos(an * 3.0))) * 0.5); }              // flakes
	else if (kind == 2) { float an = atan(gf.x, gf.y), r = length(gf); d = r - mix(0.30, 0.13, abs(fract(an / 1.2566 + 0.5) - 0.5) * 2.0); }                  // stars
	else if (kind == 3) { vec2 t = gf + vec2(0.0, 0.02); float y = fract((t.y + 0.36) * 4.2); d = max(abs(t.x) - (1.0 - y) * 0.16 - 0.10 * (0.34 - t.y), abs(t.y) - 0.33); }                       // trees
	else if (kind == 4) d = length(gf) - 0.20;                                                          // dots
	else if (kind == 5) { d = min(abs(abs(gf.x) - 0.25) - 0.05, abs(abs(gf.y) - 0.25) - 0.05); }         // a plaid
	else { vec2 q = vec2(abs(gf.x) - 0.10, gf.y + 0.04); d = min(length(q * vec2(1.0, 1.1)) - 0.10, max(abs(gf.x) - 0.03, abs(gf.y - 0.16) - 0.12)); }            // berries
	vec3 k = mix(paper, lite, smoothstep(0.02, -0.02, d) * 0.60);
	float fold = smoothstep(0.88, 1.0, edge);
	k *= 1.0 - 0.25 * fold;
	// the ribbon across, and its shadow
	float rb = block_first() || abs(on.z) < 0.5 ? min(abs(p.x), abs(p.y)) : min(block_spine(fp) * 2.0, 1.0 - 0.0 * p.x);     // (it is tied once)
	vec3 rc = kind == 2 || kind == 5 ? vec3(0.75, 0.05, 0.08) : kind == 0 || kind == 6 ? vec3(0.95, 0.92, 0.84) : vec3(0.90, 0.62, 0.15);
	k *= 1.0 - 0.35 * smoothstep(0.22, 0.13, rb);
	float sat = 0.75 + 0.35 * sin((abs(p.x) < abs(p.y) ? p.x : p.y) * 14.0);
	k = mix(k, rc * sat, step(rb, 0.125));
	if (rib > 0.5) { float l = 0.55 + 0.45 * clamp(dot(normalize(on), normalize(vec3(-0.3, 0.7, 0.6))), 0.0, 1.0); k = rc * l * 1.05; }
	ALB = k * 0.82;
	ROUGHNESS = 0.30;
	SPECULAR = 0.45;
	float foil = pow(max(0.0, sin((pq.x * 0.8 + pq.y) * 0.5 - clock * 0.8)), 16.0);
	EMI = k * (0.24 + 0.05 * heat * beat * 0.5) + vec3(1.0, 0.95, 0.85) * foil * 0.14;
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
