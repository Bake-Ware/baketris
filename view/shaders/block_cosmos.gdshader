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
// A piece is a constellation: dark glass with its own nebula deep inside, a star in the middle of each of its
// four blocks and a line drawn from one to the next. The more energy, the more of them come out.
void fragment() {
	vec3 col = inst.rgb;
	float sd = inst.a * 57.0;
	vec2 uv = face_uv(op, on);
	vec3 vd = normalize(VIEW);
	float edge = block_edge(op);
	float rim = block_rim(op, on);
	vec2 tq = face_uv(op + bk_org, on);
	vec2 par = tq - vd.xy * 0.9, near = tq - vd.xy * 0.35;                    // far in it, and not so far
	float n = fbm(par * 1.3 + vec2(0.0, clock * 0.02));
	float n2 = vnoise(par * 3.1 + n * 2.0);
	vec3 neb = mix(col * col * 0.10, col * 0.92, smoothstep(0.30, 0.75, n + 0.25 * n2 - 0.10));
	neb += mix(col.gbr, vec3(1.0), 0.2) * 0.20 * smoothstep(0.62, 0.90, n2 * n * 1.9);
	vec2 g = near * 9.0, gi = floor(g);
	float h = ihash(gi);
	float dust = step(0.80 - 0.05 * heat, h) * smoothstep(0.17, 0.03, length(fract(g) - 0.3 - 0.4 * vec2(ihash(gi + 9.0), ihash(gi + 31.0)))) * (0.45 + 0.55 * sin(clock * (1.0 + 2.0 * h) + h * 90.0));
	vec2 q = op.xy;
	float front = step(0.6, on.z);
	float line = block_spine(q);
	float r = length(q);
	float pulse = 0.5 + 0.5 * sin(clock * 1.6 + heat_t * 1.1 + dot(tq, vec2(0.7, 1.1)));
	float ln = smoothstep(0.020, 0.006, line) * step(0.16, r) * step(0.5, bk.y) * step(line, 0.5);
	float ray = 0.016 / (abs(q.x) * abs(q.y) * 26.0 + r * r * 1.4 + 0.012);
	vec3 lines = mix(col, vec3(1.0), 0.70) * (ln * (0.40 + 0.35 * pulse + 0.15 * heat) + min(ray, 1.6) * smoothstep(0.46, 0.10, r) * (0.55 + 0.25 * pulse + 0.10 * heat)) * front;
	float skin = smoothstep(0.40, 0.485, rim);                                // the glass's edge, lit
	ALBEDO = neb * 0.55 + col * skin * 0.5;
	METALLIC = 0.0;
	ROUGHNESS = 0.10;
	SPECULAR = 0.8;
	EMISSION = neb * (0.50 + 0.07 * heat + 0.06 * beat * heat * 0.4) + vec3(0.9, 0.93, 1.0) * dust * 0.55 + lines + mix(col, vec3(1.0), 0.25) * skin * (0.42 + 0.06 * heat);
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
