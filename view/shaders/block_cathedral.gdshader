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
	vec2 tq = face_uv(op + bk_org, on);
	float edge = block_edge(op);
	vec3 oq = block_in(op);
	float m = max(abs(oq.x * (1.0 - abs(on.x))), max(abs(oq.y * (1.0 - abs(on.y))), abs(oq.z * (1.0 - abs(on.z)))));
	float glass = smoothstep(0.36, 0.35, m);
	vec2 p = tq * 3.0;
	vec2 id = floor(p), f = fract(p);
	float d1 = 9.0, d2 = 9.0, idh = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = vec2(hash21(id + g), hash21(id + g + 7.7));
		float dd = length(g + o - f);
		if (dd < d1) { d2 = d1; d1 = dd; idh = hash21(id + g + 3.1); } else if (dd < d2) d2 = dd;
	}
	float lead = smoothstep(0.055, 0.03, d2 - d1) * 0.8;
	float rose = smoothstep(0.015, 0.0, abs(length(uv) - 0.22) - 0.004) * 0.8;
	lead = max(lead, rose) * glass;
	vec3 pane = mix(col * 0.55, mix(col, vec3(1.0), 0.30), idh);
	float n = fbm(tq * 8.0);
	vec3 stone = mix(vec3(0.16, 0.15, 0.15), vec3(0.34, 0.32, 0.31), n);
	stone = mix(stone, col * 0.35, 0.35);
	ALBEDO = mix(stone, mix(pane * 0.5, vec3(0.02), lead), glass);
	ROUGHNESS = mix(0.9, 0.15, glass);
	METALLIC = lead * 0.4;
	EMISSION = pane * glass * (1.0 - lead) * (0.55 + 0.16 * heat + 0.14 * beat * heat * 0.4) * (0.8 + 0.25 * sin(clock * 1.3 + idh * 20.0));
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
