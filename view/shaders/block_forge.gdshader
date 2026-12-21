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
// Molten metal: a dark skin of slag in plates that drift and part over what is under them. A body is hottest
// in its middle; a piece comes down white hot, skins over where it lies, and is lit again by the next to touch it.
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

// the skin's plates: how far from the nearest crack, and the plate's number
vec2 plates(vec2 p) {
	vec2 i = floor(p), f = p - i;
	float a = 9.0, b = 9.0, id = 0.0;
	vec2 o0 = floor(f - 0.5);                          // (the four cells round the point are enough for ones that move this little)
	for (int k = 0; k < 4; k++) {
		vec2 o = o0 + vec2(float(k & 1), float(k >> 1));
		float h = ihash(i + o), g = fract(h * 91.7);
		vec2 q = o + 0.5 + 0.30 * vec2(sin(h * 40.0 + clock * 0.25), cos(g * 40.0 + clock * 0.21)) - f;
		float d = dot(q, q);
		if (d < a) { b = a; a = d; id = h; } else b = min(b, d);
	}
	return vec2(sqrt(b) - sqrt(a), id);
}
void fragment() {
	vec3 col = inst.rgb;
	vec2 tq = face_uv(op + bk_org, on);
	vec3 oq = block_in(op);
	float rim = max(abs(oq.x), abs(oq.y)) * 2.0;                                       // 0 in the middle of a body, 1 at its skin
	float warp = vnoise(tq * 2.3 + vec2(clock * 0.06, -clock * 0.09));
	vec2 pl = plates(tq * 2.1 + warp * 0.9);
	float fine = vnoise(tq * 9.0 + 3.0);
	// how hot: its own heat, a landing's, the falling piece's
	float hot = piece > 0.9 ? 1.0 : (bk2.z > 0.5 ? 1.0 - 0.45 * bk2.w : bk.w * 0.7);
	float core = 1.0 - rim * rim;
	float open = 0.045 + 0.10 * core + 0.10 * hot + 0.022 * heat + 0.02 * beat;       // how wide the cracks stand
	float crack = 1.0 - smoothstep(open * 0.35, open + 0.12, pl.x + (fine - 0.5) * 0.10);
	float pool = smoothstep(0.62, 0.86, fract(pl.y * 7.0) * 0.60 + core * 0.36 + hot * 0.35 + (warp - 0.5) * 0.4);      // some plates have not set
	float m = max(crack, pool);
	float flow = 0.75 + 0.45 * vnoise(tq * 3.1 + vec2(warp, -(clock * 0.35 + heat_t * 0.25)));
	// the metal: its own colour, the colour's bright end where it is hottest
	vec3 deep = col * col * 0.9 + col * 0.10;
	vec3 white = mix(col, vec3(1.0, 0.93, 0.80), 0.55);
	float t = clamp(m * (0.45 + 0.40 * core + 0.45 * hot) * flow, 0.0, 1.3);
	vec3 melt = mix(deep, col * 1.15, smoothstep(0.05, 0.50, t));
	melt = mix(melt, white * 1.35, smoothstep(0.62, 1.15, t));
	float grit = vnoise(tq * 27.0);
	vec3 slag = mix(vec3(0.016, 0.014, 0.015), vec3(0.075, 0.068, 0.068), fine * 0.6 + grit * 0.4) * (0.6 + 0.8 * pl.y) + col * 0.018;
	ALBEDO = mix(slag, deep * 0.4, m);
	// the plates stand up from it
	float lift = smoothstep(0.02, 0.30, pl.x) + fine * 0.25 + grit * 0.10;
	vec2 gr = vec2(dFdx(lift), dFdy(lift)) / max(fwidth(tq.x) + fwidth(tq.y), 1e-4) * 0.42 * (1.0 - m);
	NORMAL = normalize(NORMAL - vec3(gr, 0.0));
	METALLIC = 0.55 * (1.0 - m);
	ROUGHNESS = mix(0.42 + 0.3 * fine, 0.7, m);
	float shine = 0.85 + 0.12 * heat + 0.10 * beat * heat;
	EMISSION = melt * m * shine + col * (0.012 + 0.10 * smoothstep(0.16, 0.0, pl.x) + 0.5 * hot * hot) * (1.0 - m)
		+ col * smoothstep(0.84, 1.0, rim) * 0.20;                                      // its skin glows a little too: where it ends stays plain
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
