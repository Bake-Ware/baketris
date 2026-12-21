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
	// paint put on thick: strokes one over another, their ridges catching the light
	vec3 k = col * 0.72;
	float hgt = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float an = block_own(sd) * 1.7 + float(kind) * 0.7 + fi * 1.05 + (kind % 2 == 0 ? 0.5 : -0.4);
		vec2 q = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * face_uv(op + bk_org, on);
		vec2 g = q * vec2(2.4 + fi, 5.0 + fi * 2.0) + fi * 17.0;
		g.x += inoise(g * 0.8) * 0.9;
		vec2 id = floor(g), f = fract(g) - 0.5;
		float h = ihash(id);
		float m = smoothstep(0.5, 0.36, abs(f.y)) * smoothstep(0.5, 0.30, abs(f.x)) * step(0.25, h);
		float br = inoise(vec2(g.x * 2.0, g.y * 22.0) + h * 50.0);
		vec3 c = mix(col * 0.55, mix(col, vec3(1.0, 0.95, 0.80), 0.30), pow(h, 1.6));
		c = mix(c, col.gbr, 0.04 * ihash(id + 4.0));
		k = mix(k, c, m * (0.65 + 0.35 * br));
		hgt = mix(hgt, 0.5 + 0.5 * br + fi * 0.15, m);
	}
	vec2 gr = vec2(dFdx(hgt), -dFdy(hgt));
	float lit = clamp(0.5 + dot(gr, vec2(-1.6, 1.6)), 0.0, 1.4);
	k *= 0.70 + 0.50 * lit;
	float rim = smoothstep(0.86, 1.0, edge + (hgt - 0.5) * 0.10);
	k = mix(k, vec3(0.05, 0.03, 0.08) + col * 0.10, rim * 0.80);
	float l = 0.75 + 0.25 * dot(on, normalize(vec3(-0.4, 0.7, 0.5)));
	EMI = k * l * (1.0 + 0.10 * heat * beat * 0.5);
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
