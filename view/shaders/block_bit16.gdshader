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
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec3 n = normalize(NORMAL);
	float l = clamp(dot(normalize(on), normalize(vec3(-0.45, 0.75, 0.55))), 0.0, 1.0);
	float h = (on.y * 0.5 + 0.5) * 0.3 + l * 0.75;
	vec2 pxl = floor((fp + 0.5) * 16.0);
	float di = (mod(pxl.x + pxl.y, 2.0) - 0.5) * 0.10 * step(max(abs(on.x), max(abs(on.y), abs(on.z))), 0.97);
	// a ramp of six, the dark end to violet and the light to yellow, as they drew it by hand
	float st = clamp(floor((h + di) * 6.0) / 5.0, 0.0, 1.0);
	vec3 lo = mix(col * 0.20, vec3(0.10, 0.02, 0.22), 0.45);
	vec3 hi = mix(col, vec3(1.0, 0.95, 0.65), 0.62);
	vec3 k = st < 0.5 ? mix(lo, col, st * 2.0) : mix(col, hi, st * 2.0 - 1.0);
	// the emblem, pressed in
	vec2 g = abs(fp) * 16.0;
	float e = 0.0;
	if (kind == 0) e = step(g.x, 1.6) * step(g.y, 4.5);
	else if (kind == 1) e = step(max(g.x, g.y), 4.0) * step(2.2, max(g.x, g.y));
	else if (kind == 2) e = step(g.x + g.y, 4.6);
	else if (kind == 3) e = step(abs(length(fp * 16.0) - 3.4), 1.0);
	else if (kind == 4) e = step(abs(g.x - g.y), 1.0) * step(g.x, 4.0);
	else if (kind == 5) e = step(min(g.x, g.y), 1.0) * step(max(g.x, g.y), 4.2);
	else e = step(abs(fp.y * 16.0 + g.x * 0.9 - 1.0), 1.4) * step(g.x, 4.4);
	k = mix(k, st > 0.55 ? col * 0.5 : hi, e * step(0.6, abs(on.x) + abs(on.y) > 0.8 && abs(on.z) < 0.5 ? 0.0 : 1.0) * 0.75);
	float gl = fract((fp.x + fp.y) * 0.6 - clock * 0.45 + inst.a * 0.6 + MODEL_MATRIX[3].x * 0.06 - MODEL_MATRIX[3].y * 0.06);
	k += hi * step(0.93, gl) * 0.6;
	EMI = k * (0.92 + 0.10 * heat * beat);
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
