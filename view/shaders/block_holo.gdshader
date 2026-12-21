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

	float row_ = floor((MODEL_MATRIX[3].y + VERTEX.y) * 3.0);
	float t_ = floor(clock * 9.0);
	VERTEX.x += (ihash(vec2(row_, t_)) - 0.5) * 0.10 * step(0.965 - 0.02 * heat, ihash(vec2(row_ + 7.0, t_)));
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
	vec3 n = normalize(NORMAL), vd = normalize(VIEW);
	vec2 p = fp * 2.0;
	float m = max(abs(fq.x), abs(fq.y)) * 2.0;
	float T = clock + heat_t * 0.5;
	vec3 wp = MODEL_MATRIX[3].xyz;
	float yy = wp.y + fp.y;
	float scan = 0.70 + 0.30 * step(0.42, fract(yy * 9.0 - T * 0.7));
	float sweep = pow(max(0.0, 1.0 - abs(fract(yy * 0.045 - T * 0.12) - 0.5) * 9.0), 2.0);
	float fr = pow(1.0 - clamp(dot(n, vd), 0.0, 1.0), 1.6);
	float fl = 0.90 + 0.10 * step(0.12, fract(sin(floor(T * 13.0) * 7.3 + sd) * 913.1));
	// what it is a picture of: a solid, turning in there
	vec2 q = p;
	float rot = T * 0.9 + sd;
	
	float d = 9.0;
	int N = kind == 0 ? 2 : kind == 1 ? 4 : kind == 2 ? 3 : kind == 3 ? 6 : kind == 4 ? 5 : kind == 5 ? 3 : 4;
	for (int i = 0; i < N; i++) {                              // the edges of a turning prism
		float t0 = rot + 6.2832 * float(i) / float(N), t1 = rot + 6.2832 * float(i + 1) / float(N);
		float top = kind == 2 || kind == 5 ? 0.0 : 0.46, bt = 0.46;
		float ph_ = kind == 5 ? -1.0 : 1.0;
		vec2 A = vec2(cos(t0) * 0.46, -0.36 * ph_ + sin(t0) * 0.13), B = vec2(cos(t1) * 0.46, -0.36 * ph_ + sin(t1) * 0.13);
		vec2 C = vec2(cos(t0) * top, 0.36 * ph_ + sin(t0) * 0.13 * step(0.1, top)), D = vec2(cos(t1) * top, 0.36 * ph_ + sin(t1) * 0.13 * step(0.1, top));
		vec2 pa = q - A, ba = B - A;
		d = min(d, length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)));
		pa = q - C; ba = D - C;
		if (top > 0.1) d = min(d, length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)));
		pa = q - A; ba = C - A;
		d = min(d, length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)));
	}
	vec3 k = col * (0.20 + 0.10 * p.y * 0.5);
	k += mix(col, vec3(1.0), 0.45) * smoothstep(0.055, 0.02, d) * 0.85 + col * exp(-d * 10.0) * 0.35;
	k += mix(col, vec3(0.6, 1.0, 1.0), 0.30) * (smoothstep(0.86, 0.94, m) * 0.95 + fr * 0.5);
	vec2 gr = abs(fract(p * 4.0) - 0.5);
	k += col * smoothstep(0.46, 0.50, max(gr.x, gr.y)) * 0.18;
	k = k * scan * fl + mix(col, vec3(1.0), 0.5) * sweep * 0.45;
	float irid = 0.5 + 0.5 * sin(dot(n, vd) * 9.0 + yy * 2.0 + T);
	k = mix(k, k.gbr, irid * 0.10);
	EMI = k * (1.02 + 0.28 * heat * beat * 0.4);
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
