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
// Packed sand, seven sands. The wind laid it in thin layers that run on through a whole body, like the
// bottles they sell; its edges crumble, and grains run off whatever hangs over a hole.
varying flat float grain_;
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	grain_ = 0.0;
	if (COLOR.r > 0.5) {                               // a grain that falls off the underside: UV2 its place across and its number
		grain_ = 1.0;
		float h = bk_h(UV2.y + inst.a * 3.0), g = bk_h(UV2.y * 1.7 + inst.a * 5.0 + 0.3);
		float gate = smoothstep(0.35, 0.55, vnoise(vec2(clock * 0.45 + inst.a * 40.0, 0.5 + UV2.x * 3.0)));
		float t = fract(clock * (0.9 + 0.3 * h) + g);
		bool over = !bk_has(bk.x, 2) && bk_who != 2 && raw_inst < 0.5 && dying < 0.5;
		float s = over ? gate * (1.0 - t * t) * step(0.5, 1.0 - step(0.985, t)) : 0.0;
		vec3 c = vec3(UV2.x + (h - 0.5) * 0.10, -0.47 - 0.85 * t * t, 0.30 + 0.16 * (g - 0.5));
		VERTEX = c + VERTEX * s * (0.7 + 0.6 * h);
	} else VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	turn = morph_glow(MODEL_MATRIX[3].xyz);
	VERTEX = block_die(morph_shape(block_weld(VERTEX, op), MODEL_MATRIX[3].xyz), bn, CUSTOM0, inst.a, MODEL_MATRIX[3].xyz);
	NORMAL = bn;
	bk_light.a = CUSTOM1.x * dying;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}
// one layer: the sand as it is, bleached, or damp
vec3 lay(float h, vec3 col, vec3 pale, vec3 deep) {
	return h < 0.42 ? mix(col, pale, h * 1.2) : (h < 0.74 ? mix(pale, col, 0.25) : mix(deep, col, (h - 0.74) * 2.0));
}
void fragment() {
	vec3 col = inst.rgb;
	vec3 q3 = op + bk_org;
	vec2 tq = face_uv(q3, on);
	float edge = block_edge(op);
	float px = fwidth(tq.x) + fwidth(tq.y);                                             // how much of it one dot of the screen covers
	// the layers: the same height all through a body, sagging and lapping a little
	float sag = (vnoise(vec2(q3.x * 0.75 + 7.0, q3.y * 0.22 + float(bk_kind))) - 0.5) * 0.62 + (vnoise(vec2(q3.x * 2.6, 3.7 + q3.z)) - 0.5) * 0.13;
	float y = (q3.y + sag + q3.z * 0.12) * 5.2;
	float id = floor(y), f = y - id;
	float h0 = ihash(vec2(id, float(bk_kind) * 7.0 + 3.0)), h1 = ihash(vec2(id - 1.0, float(bk_kind) * 7.0 + 3.0));
	float aa = clamp(px * 5.2, 0.02, 0.5);
	float lum_ = dot(col, vec3(0.30, 0.59, 0.11));
	vec3 pale = mix(col, vec3(0.95, 0.80, 0.58), 0.08 + 0.26 * smoothstep(0.02, 0.16, lum_)) + 0.02;                          // three of one sand: as it is, bleached, and the damp one
	vec3 deep = col * mix(vec3(0.62, 0.50, 0.44), vec3(0.72), smoothstep(0.02, 0.3, lum_));
	vec3 sand = mix(lay(h1, col, pale, deep), lay(h0, col, pale, deep), smoothstep(0.0, aa, f));
	float seam = smoothstep(0.16 + aa, 0.0, f);                                         // the dark line a gust left
	sand *= 1.0 - 0.26 * seam * step(0.3, h0);
	// grains
	float fine = 1.0 - smoothstep(0.026, 0.050, px);
	vec2 rq = mat2(vec2(0.83, 0.56), vec2(-0.56, 0.83)) * tq;
	float g1 = ihash(floor(rq * 40.0)), g2 = ihash(floor(rq.yx * 23.0) + 40.0);
	float g = mix(ihash(floor(rq * 17.0)) * 0.55 + 0.22, g1 * 0.62 + g2 * 0.38, fine);
	sand *= 0.80 + 0.40 * g;
	// the edge crumbles
	float loose = smoothstep(0.80, 1.0, edge + (vnoise(tq * 11.0) - 0.5) * 0.34);
	sand = mix(sand, mix(deep, pale, step(0.42, g)), loose * 0.75);
	ALBEDO = grain_ > 0.5 ? pale : sand;
	NORMAL = normalize(NORMAL + vec3(g1 - 0.5, g2 - 0.5, 0.0) * 0.42 * fine + vec3(0.0, (f - 0.5) * 0.22, 0.0) * (1.0 - grain_));
	ROUGHNESS = 1.0;
	SPECULAR = 0.12;
	EMISSION = ALBEDO * (0.17 + 0.03 * heat + 0.05 * beat * heat * 0.4);
	EMISSION += vec3(1.0, 0.93, 0.8) * step(0.986, g1) * fine * (0.10 + 0.25 * pow(0.5 + 0.5 * sin(clock * 2.0 + g2 * 60.0), 6.0));      // mica
	EMISSION += col * piece * 0.10;
	// armed: the piece burns
	float a = armed * step(0.9, piece);
	if (a > 0.0) {
		float edge = block_edge(op);
		float f = fbm(face_uv(op, on) * 3.0 + vec2(inst.a * 57.0, -clock * 3.0));
		vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), f) * (1.2 + 1.6 * pow(edge, 2.0)) * (0.8 + 0.3 * sin(clock * 14.0));
		EMISSION = mix(EMISSION, fire * 0.42, a * (0.45 + 0.45 * f));
		ALBEDO = mix(ALBEDO, vec3(0.25, 0.06, 0.02), a * 0.8);
	}
	EMISSION = mix(EMISSION, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = ALBEDO, emi = EMISSION;
	block_end(alb, emi, op, on);
	ALBEDO = alb;
	EMISSION = emi;
}
