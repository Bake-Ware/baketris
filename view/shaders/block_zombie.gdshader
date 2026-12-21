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
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec2 p = fp * 2.0;
	float m = ifbm(tq * 4.0);
	float rot = smoothstep(0.48, 0.66, ifbm(tq * 2.2 + 2.0 * 3.7));
	vec3 skin = mix(col * 0.85, vec3(0.36, 0.42, 0.28), 0.22) * (0.55 + 0.75 * m);
	float vein = smoothstep(0.05, 0.0, abs(inoise(tq * 3.5) - 0.5)) * 0.6;
	skin = mix(skin, col * 0.22 + vec3(0.03, 0.0, 0.05), vein);
	skin = mix(skin, vec3(0.30, 0.05, 0.06) * (0.6 + 0.8 * m), rot * 0.60);
	vec3 k = skin;
	float T = clock;
	float wet = 0.0;
	if (kind == 0 || kind == 3) {                               // an eye, that looks about
		vec2 look = vec2(sin(T * 0.7 + sd), cos(T * 0.53 + sd * 2.0)) * 0.16 * step(0.3, fract(T * 0.21 + sd));
		float sc = kind == 3 ? 0.8 : 1.0;
		float e = length(p * vec2(1.0, 1.12)) * sc;
		float lid = step(abs(p.y), 0.50 * smoothstep(0.0, 0.06, abs(fract(T * 0.19 + sd * 0.37) - 0.02)));
		if (e < 0.56 && lid > 0.5) {
			vec2 q = p - look;
			float r = length(q);
			k = mix(vec3(0.86, 0.82, 0.62), vec3(0.75, 0.25, 0.22), smoothstep(0.30, 0.56, e) * (0.4 + 0.6 * step(0.5, inoise(vec2(atan(q.y, q.x) * 6.0, r * 2.0)))));
			k = mix(k, col * (0.7 + 0.5 * inoise(vec2(atan(q.y, q.x) * 9.0, 1.0))), smoothstep(0.27, 0.24, r));
			k = mix(k, vec3(0.01), smoothstep(0.13, 0.11, r));
			k += vec3(0.8) * smoothstep(0.07, 0.04, length(q - vec2(-0.09, 0.10)));
			wet = 1.0;
		} else k *= 0.55 + 0.45 * smoothstep(0.56, 0.75, e);
	} else if (kind == 1 || kind == 6) {                        // a mouth, all teeth
		float w = abs(p.x);
		float op_ = 0.30 + 0.09 * sin(T * 2.0 + heat_t + sd);
		float y = abs(p.y) - op_ * (1.0 - w * w * 1.4);
		if (w < 0.80 && y < 0.0) {
			k = vec3(0.07, 0.0, 0.015);
			float tx = fract(p.x * 3.6 + 0.5 * step(p.y, 0.0)) - 0.5;
			float tl = 0.17 + 0.05 * ihash(vec2(floor(p.x * 3.6 + 0.5 * step(p.y, 0.0)), sign(p.y) + sd));
			if (abs(tx) < 0.43 && y > -tl * (1.0 - abs(tx) * 1.2)) k = mix(vec3(0.80, 0.74, 0.48), vec3(0.35, 0.26, 0.10), abs(tx) * 1.6 + m * 0.3);
		} else k = mix(k, vec3(0.32, 0.04, 0.07), smoothstep(0.10, 0.0, y) * step(w, 0.9));
	} else if (kind == 2 || kind == 5) {                        // sewn up
		float y = kind == 2 ? p.y - 0.12 * sin(p.x * 3.0 + sd) : p.x - 0.10 * sin(p.y * 3.0 + sd);
		float x = kind == 2 ? p.x : p.y;
		k = mix(k, vec3(0.10, 0.01, 0.02), smoothstep(0.05, 0.02, abs(y)) * step(abs(x), 0.85));
		float st = abs(fract(x * 3.2) - 0.5);
		k = mix(k, vec3(0.015), smoothstep(0.09, 0.05, st) * step(abs(y), 0.20) * step(abs(x), 0.8));
		k += vec3(0.2) * smoothstep(0.06, 0.02, length(vec2((fract(x * 3.2) - 0.5) / 3.2, abs(y) - 0.20)));
	} else {                                                    // what it thinks with
		vec2 q = p + 0.12 * vec2(sin(p.y * 9.0), sin(p.x * 8.0 + 1.0));
		float g = abs(sin(q.x * 9.0 + 2.2 * sin(q.y * 5.0 + sd)) * 0.6 + sin(q.y * 8.0 + 2.0 * sin(q.x * 4.0)) * 0.4);
		float in_ = smoothstep(0.80, 0.70, length(p * vec2(1.0, 1.05)));
		k = mix(k, mix(vec3(0.22, 0.03, 0.08), mix(col, vec3(0.95, 0.65, 0.70), 0.45), smoothstep(0.05, 0.55, g)), in_);
		k *= 1.0 - 0.6 * smoothstep(0.06, 0.0, abs(p.x)) * in_;
		wet = in_ * 0.6;
	}
	k = mix(k, col * 0.18, smoothstep(0.84, 1.0, edge) * 0.7);
	ALB = k * 0.80;
	ROUGHNESS = mix(0.55, 0.12, wet);
	SPECULAR = 0.5;
	EMI = k * 0.24 + col * 0.10 * smoothstep(0.75, 0.98, edge) * (1.0 + heat * beat * 0.5);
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
