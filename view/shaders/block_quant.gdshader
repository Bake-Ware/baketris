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
	vec2 p = fp * 2.0;
	float r = length(p), an = atan(p.y, p.x);
	float T = clock * 1.2 + heat_t * 0.7 + block_own(sd);
	// where it probably is: each an orbital of its own
	float ps = 0.0;
	if (kind == 0) ps = cos(an) * cos(an) * r * r * 5.0 * exp(-r * 2.6);
	else if (kind == 1) ps = exp(-r * 2.2) * 1.1;
	else if (kind == 2) ps = pow(abs(cos(an * 2.0)), 1.4) * r * r * 5.0 * exp(-r * 2.6);
	else if (kind == 3) ps = abs(cos(r * 6.0)) * exp(-r * 1.3) * 1.0;
	else if (kind == 4) ps = pow(abs(sin(an * 2.0)), 1.4) * r * r * 5.0 * exp(-r * 2.6);
	else if (kind == 5) ps = pow(abs(cos(an * 1.5 + 0.8)), 2.0) * r * r * 6.0 * exp(-r * 2.8);
	else ps = sin(an) * sin(an) * r * r * 5.0 * exp(-r * 2.6);
	float ph_ = sin(T + (kind == 0 || kind == 2 || kind == 4 || kind == 6 ? sign(cos(an * (kind == 0 ? 1.0 : 2.0))) * 1.57 : 0.0));
	float spin = 0.75 + 0.25 * ph_;
	// and dots where it was found to be
	vec2 g = floor(p * 15.0 + 60.0);
	float dots = step(1.0 - clamp(ps * 0.55, 0.0, 0.75), ihash(g + floor(T * 3.0 + ihash(g) * 4.0) * 17.0));
	vec3 k = col * 0.26;
	k += col * ps * 1.25 * spin;
	k += mix(col, vec3(1.0), 0.55) * dots * 0.42;
	float lv = abs(fract(ps * 4.0 - T * 0.25) - 0.5);
	k += col * smoothstep(0.10, 0.02, lv) * 0.28 * step(0.08, ps);
	float m = max(abs(fq.x), abs(fq.y)) * 2.0;
	float dash = step(0.35, fract((abs(p.x) > abs(p.y) ? p.y : p.x) * 3.0 + T * 0.4 + 0.5));
	k += mix(col, vec3(1.0), 0.3) * smoothstep(0.86, 0.90, m) * mix(0.35, 0.95, dash);
	k *= abs(on.z) > 0.5 ? 1.0 : 0.6;
	EMI = k * (0.95 + 0.22 * heat * beat * 0.4);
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
