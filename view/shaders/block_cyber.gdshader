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
	vec2 fq = face_xy(block_in(op), on);
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec3 n = normalize(NORMAL), vd = normalize(VIEW);
	vec2 p = fp * 2.0;
	fq = abs(fq) * 2.0;
	float m = max(fq.x, fq.y);
	float gr = ifbm(tq * 5.0);
	// a plate of worn armour, cut corners, lit seams
	float cut = fq.x + fq.y;
	vec3 plate = mix(vec3(0.050, 0.055, 0.070), vec3(0.11, 0.115, 0.135), gr);
	plate = mix(plate, col * 0.42, 0.55);
	float seam = smoothstep(0.035, 0.015, abs(m - 0.74)) * step(cut, 1.40);
	seam = max(seam, smoothstep(0.035, 0.015, abs(cut - 1.40)) * step(m, 0.76));
	float scr = smoothstep(0.80, 0.92, vnoise(vec2(uv.x * 4.0 + uv.y * 16.0, uv.y * 40.0) + sd));
	plate += scr * 0.12;
	// the light in it: each its own sign
	float T = clock + heat_t * 0.6;
	float s = 0.0;
	vec2 a_ = abs(p);
	if (kind == 0) s = step(abs(a_.x - 0.22), 0.07) * step(a_.y, 0.46);
	else if (kind == 1) s = step(abs(max(a_.x, a_.y) - 0.36), 0.07);
	else if (kind == 2) s = step(abs(a_.x + p.y * 0.0 - 0.30 + abs(p.y + 0.10) * 0.0), 0.0) + step(abs(p.y - 0.30 + a_.x * 0.9), 0.08) + step(abs(p.y + 0.10 + a_.x * 0.9 - 0.0), 0.08) * step(a_.x, 0.46);
	else if (kind == 3) s = step(abs(length(p) - 0.36), 0.06) + step(length(p), 0.13);
	else if (kind == 4) s = step(abs(p.x + p.y), 0.09) * step(a_.x, 0.40) + step(abs(p.x + p.y - 0.36), 0.06) * step(a_.x, 0.40) + step(abs(p.x + p.y + 0.36), 0.06) * step(a_.x, 0.40);
	else if (kind == 5) s = step(a_.y, 0.07) * step(a_.x, 0.44) + step(abs(p.x - 0.2), 0.07) * step(abs(p.y - 0.2), 0.20) + step(abs(p.x + 0.2), 0.07) * step(abs(p.y + 0.2), 0.20);
	else s = step(abs(p.y - 0.26 * sign(sin(p.x * 11.0))), 0.07) * step(a_.x, 0.44) + step(0.95, cos(p.x * 11.0 + 1.5708)) * step(a_.y, 0.28) * 0.0 + step(a_.x, 0.05) * step(a_.y, 0.28);
	s = min(s, 1.0);
	if (abs(on.z) > 0.5) {                                    // its sign once, and a line of light from it through the rest
		float sp = block_spine(fp) * 2.0;
		s = block_first() ? max(s, step(sp, 0.05) * step(0.52, max(a_.x, a_.y))) : max(step(sp, 0.05), step(abs(length(p) - 0.13), 0.05));
	}
	float fl = 0.86 + 0.14 * step(0.06, fract(sin(floor(T * 9.0) * 3.7 + sd) * 43.7));
	float halo = 0.0;
	halo = exp(-max(abs(max(a_.x, a_.y) - 0.30), 0.0) * 5.0) * 0.12;
	float run = pow(0.5 + 0.5 * sin(atan(p.y, p.x) * 2.0 - T * 3.0 + sd), 4.0);
	vec3 lit = mix(col, vec3(1.0), 0.25);
	ALB = plate * (1.0 - s);
	METALLIC = 0.65;
	ROUGHNESS = 0.30 + 0.2 * gr;
	EMI = lit * s * 1.15 * fl + col * seam * (0.55 + 0.75 * run) + col * halo;
	EMI += col * 0.26 * smoothstep(0.82, 1.0, edge);
	EMI *= 0.95 + 0.30 * heat * beat * 0.4;
	EMI += plate * 0.30;
	// wet
	vec3 rf = reflect(-vd, n);
	EMI += (vec3(1.0, 0.15, 0.55) * smoothstep(0.2, 0.7, rf.x) + vec3(0.1, 0.7, 1.0) * smoothstep(0.2, 0.7, -rf.x)) * 0.10 * (0.4 + gr);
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
