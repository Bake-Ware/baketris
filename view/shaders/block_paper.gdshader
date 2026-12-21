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
	float fib = vnoise(uv * vec2(90.0, 14.0) + sd) * 0.5 + vnoise(uv * vec2(13.0, 80.0) + sd) * 0.5;
	float deckle = smoothstep(0.90, 0.99, edge + (vnoise(tq * 24.0) - 0.5) * 0.10);
	// each its own printed sheet, folded into the piece: creases where the blocks meet
	vec2 p = tq * 2.0;
	float px = max(fwidth(p.x), fwidth(p.y)) * 1.2, pat = 0.0;
	if (bk_kind == 0) { vec2 g = p * vec2(1.0, 2.0); g.x += 0.5 * mod(floor(g.y), 2.0); float r = length(vec2(fract(g.x) - 0.5, fract(g.y) * 0.5)); pat = smoothstep(px, -px, abs(abs(r - 0.34) - 0.07) - 0.028); }                     // waves
	else if (bk_kind == 1) { vec2 g = fract(p * 1.5) - 0.5; pat = smoothstep(px, -px, length(g) - 0.17) + smoothstep(px, -px, abs(length(g) - 0.31) - 0.03); }                 // rings
	else if (bk_kind == 2) { vec2 g = fract(p * 1.5) - 0.5; float a = atan(g.y, g.x); pat = smoothstep(px, -px, length(g) - 0.20 - 0.13 * cos(a * 5.0)); }                       // blossom
	else if (bk_kind == 3) { pat = smoothstep(px, -px, abs(fract(p.x * 1.2 + 0.18 * sin(p.y * 6.2832)) - 0.5) - 0.13); }                                   // water
	else if (bk_kind == 4) { vec2 g = abs(fract(p * 1.25) - 0.5); pat = smoothstep(px, -px, abs(g.x + g.y - 0.36) - 0.055) + smoothstep(px, -px, g.x + g.y - 0.13); }           // diamonds
	else if (bk_kind == 5) { vec2 g = p * 1.5, i = floor(g), f = fract(g); pat = mod(i.x + i.y, 2.0) > 0.5 ? step(f.x, f.y) : step(1.0 - f.x, f.y); pat *= 0.8; }                      // triangles
	else { vec2 g = fract(p * 1.5); pat = smoothstep(px, -px, min(abs(g.x - 0.5), abs(g.y - 0.5)) - 0.05) + step(max(abs(g.x - 0.5), abs(g.y - 0.5)), 0.16); }                       // a weave
	pat = clamp(pat, 0.0, 1.0);
	float crease = 0.0;
	if (bk_has(bk.y, op.x > 0.0 ? 8 : 4)) crease = max(crease, smoothstep(0.025, 0.0, 0.5 - abs(op.x)));
	if (bk_has(bk.y, op.y > 0.0 ? 1 : 2)) crease = max(crease, smoothstep(0.025, 0.0, 0.5 - abs(op.y)));
	float slope = 0.06 * sign(op.x + 0.001) * (bk_has(bk.y, 8) || bk_has(bk.y, 4) ? 1.0 : 0.0) * smoothstep(0.0, 0.5, abs(op.x));
	vec3 print_ = mix(col, mix(col, vec3(1.0, 0.95, 0.84), 0.62), pat * 0.62);
	ALBEDO = mix(print_ * (0.86 + 0.14 * fib) * (1.0 + slope), vec3(0.96, 0.92, 0.84), deckle * 0.85);
	ALBEDO = mix(ALBEDO, ALBEDO * 0.55 + 0.06, crease * 0.75);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	EMISSION = col * (0.16 + heat * 0.06 + 0.08 * beat * heat * 0.4);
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
