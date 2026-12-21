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
// the icing runs on over a piece: its edge is only where the piece's is
// Seven bakes. A piece is one cake: sponge with a line of filling all through it, and icing poured over the
// top of the whole of it, that has run down as far as it would. What is strewn on it goes by its kind.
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
	vec3 q3 = op + bk_org;
	vec2 tq = face_uv(q3, on);
	float edge = block_edge(op);
	float px = fwidth(tq.x) + fwidth(tq.y);
	float front = 1.0 - step(0.6, abs(on.y));
	// the sponge: holes, a browned skin, tinted with what is in it
	float n = fbm(tq * 6.0);
	vec2 hg = tq * 9.0, hi = floor(hg);
	float hh = ihash(hi + 60.0);
	float hole = step(0.45, hh) * smoothstep(0.02, -0.02 - px * 4.0, length((fract(hg) - 0.5 - 0.35 * (vec2(ihash(hi + 71.0), ihash(hi + 83.0)) - 0.5)) * vec2(0.8, 1.2)) - 0.10 - 0.16 * (hh - 0.45));
	vec3 rich = pow(col, vec3(1.25));
	vec3 sponge = mix(vec3(0.62, 0.32, 0.10), rich, 0.80) * (0.66 + 0.50 * n);
	sponge *= 1.0 - 0.42 * hole;
	sponge = mix(sponge, vec3(0.32, 0.13, 0.035), smoothstep(0.72, 1.0, edge) * 0.70);
	// the filling
	float fy = op.y + 0.03 + (vnoise(vec2(tq.x * 4.0, 3.0)) - 0.5) * 0.09;
	float fill = smoothstep(0.075 + px, 0.075, abs(fy)) * front;
	vec3 cream = bk_kind == 0 || bk_kind == 4 ? vec3(0.96, 0.90, 0.80) : bk_kind == 2 || bk_kind == 6 ? vec3(0.62, 0.05, 0.07) : vec3(0.98, 0.93, 0.84);
	vec3 c = mix(sponge, cream * (0.80 + 0.35 * smoothstep(-0.07, 0.07, fy)), fill);
	// the icing
	bool open_ = !bk_has(bk.y, 1);
	float run = 0.22 + 0.42 * pow(vnoise(vec2(tq.x * 4.3 + 5.0, floor(q3.y) * 3.0 + 1.5)), 1.4) + 0.05 * sin(tq.x * 23.0);
	float y = 0.5 - op.y - run;
	float ice = open_ ? (on.y > 0.6 ? 1.0 : smoothstep(px, -px, y) * step(-0.6, on.y)) : 0.0;
	vec3 icing = mix(rich, vec3(1.0), 0.05);
	float lip = smoothstep(-0.10, -0.01, y) * ice * front;                    // it is thick: lit along its edge, dark under it
	icing *= 1.0 - 0.28 * lip;
	icing += vec3(0.45) * smoothstep(0.055, 0.0, abs(y + 0.115)) * front * 0.5;
	c *= 1.0 - 0.45 * smoothstep(0.09, 0.0, y) * step(0.0, y) * (open_ ? 1.0 : 0.0) * front;
	c = mix(c, icing, ice);
	// strewn on it
	vec2 g = tq * 7.0, i = floor(g), q = fract(g) - 0.5;
	float h = ihash(i), an = h * 40.0;
	q = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * (q - 0.3 * (vec2(ihash(i + 5.0), ihash(i + 11.0)) - 0.5));
	float bit_ = 0.0;
	vec3 bc = vec3(1.0);
	if (bk_kind == 0) { bit_ = step(0.55, h) * step(length(vec2(max(abs(q.x) - 0.18, 0.0), q.y)), 0.09); bc = 0.55 + 0.45 * cos(6.28 * (h * 7.0 + vec3(0.0, 0.33, 0.67))); }            // hundreds and thousands
	else if (bk_kind == 1) { bit_ = step(0.66, h) * step(length(q), 0.30); bc = mix(vec3(0.05, 0.06, 0.28), vec3(0.45, 0.55, 0.95), smoothstep(0.05, -0.28, q.y + q.x)); }           // berries
	else if (bk_kind == 2) { bit_ = step(abs(fract(tq.x * 2.2 + tq.y * 2.2) - 0.5), 0.10); bc = vec3(1.0, 0.98, 0.90); }                                      // lemon, piped
	else if (bk_kind == 3) { bit_ = step(0.60, h) * step(max(abs(q.x), abs(q.y)), 0.13); bc = vec3(0.16, 0.07, 0.035); }                                      // chocolate chips
	else if (bk_kind == 4) { float r = length(uv) * 6.0 + atan(uv.y, uv.x) / 6.2832; bit_ = step(abs(fract(r) - 0.5), 0.17); bc = vec3(0.93, 0.86, 0.98); }                   // a swirl
	else if (bk_kind == 5) { bit_ = step(0.52, h) * step(length(q * vec2(0.8, 1.9)), 0.22); bc = mix(vec3(0.50, 0.32, 0.10), vec3(0.85, 0.72, 0.38), ihash(i + 3.0)); }                   // nuts
	else { bit_ = step(abs(fract(tq.x * 1.4 - tq.y * 2.6 + 0.12 * sin(tq.x * 9.0)) - 0.5), 0.09); bc = vec3(0.30, 0.11, 0.03); }                                  // caramel in threads
	bit_ *= smoothstep(-0.02, -0.07, y) * ice;
	c = mix(c, bc, bit_);
	ALBEDO = c;
	ROUGHNESS = mix(0.92, 0.18, ice);
	SPECULAR = mix(0.15, 0.6, ice);
	EMISSION = c * (0.12 + 0.03 * heat + 0.05 * beat * heat * 0.4) + vec3(1.0, 0.35, 0.05) * (1.0 - ice) * heat * 0.02;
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
