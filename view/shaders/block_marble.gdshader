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
varying vec3 ocam;
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	kind = bk_kind;

	ocam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX;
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
	// a ball of glass: what is twisted inside it, found along the bent ray
	vec3 n = normalize(on);
	vec3 ro = op / 0.485;
	vec3 vd = normalize(-ocam);
	vec3 rd = refract(vd, n, 0.72);
	float a1 = sd * 1.3, a2 = sd * 2.1 + clock * 0.15;
	mat2 r1 = mat2(vec2(cos(a1), sin(a1)), vec2(-sin(a1), cos(a1)));
	mat2 r2 = mat2(vec2(cos(a2), sin(a2)), vec2(-sin(a2), cos(a2)));
	float den = 0.0;
	vec3 acc = vec3(0.0);
	vec3 c2 = mix(col, vec3(1.0, 0.96, 0.85), 0.50);
	for (int i = 0; i < 9; i++) {
		vec3 p = ro + rd * (0.12 + float(i) * 0.19);
		if (dot(p, p) > 1.0) break;
		p.xy = r1 * p.xy;
		p.xz = r2 * p.xz;
		float tw = p.y * (kind < 3 ? 2.6 : 1.2) ;
		float an = atan(p.z, p.x) + tw;
		float rr = length(p.xz);
		float arms = kind < 2 ? 3.0 : kind < 4 ? 4.0 : kind < 6 ? 2.0 : 6.0;
		float v = smoothstep(0.35, 0.0, abs(sin(an * arms * 0.5)) * (0.4 + rr)) * smoothstep(0.80, 0.45, rr) * smoothstep(0.92, 0.6, abs(p.y));
		float sw = smoothstep(0.10, 0.0, abs(rr - 0.62 + 0.10 * sin(an * 2.0))) * 0.5;
		float d = clamp(v + sw * 0.6, 0.0, 1.0) * 0.55;
		vec3 cc = mix(col * 1.15, c2, step(0.0, sin(an * arms + 1.0)) * 0.6);
		acc += (1.0 - den) * d * cc * (0.72 + 0.28 * p.y);
		den += (1.0 - den) * d;
	}
	vec3 glass = col * 0.75;
	float through = 0.5 + 0.5 * dot(rd, vec3(0.25, -0.75, 0.0));
	vec3 k = acc + (1.0 - den) * glass * (0.55 + 1.1 * pow(through, 2.0));
	vec3 r = reflect(vd, n);
	float fr = 0.04 + 0.96 * pow(1.0 - clamp(-dot(vd, n), 0.0, 1.0), 4.0);
	vec3 sky = mix(vec3(0.30, 0.20, 0.12), vec3(0.9, 0.95, 1.0), smoothstep(-0.1, 0.5, r.y));
	float win = step(0.35, r.y) * step(abs(r.x + 0.25), 0.35) * step(0.05, abs(r.x + 0.25)) * step(abs(r.y - 0.62), 0.20) * step(0.03, abs(r.y - 0.62));
	k += sky * fr * 0.30 + vec3(1.0) * win * 0.45;
	k += vec3(1.0) * pow(max(0.0, dot(r, normalize(vec3(0.5, -0.6, 0.3)))), 8.0) * col * 0.6;      // the light gathered at the bottom
	ALB = vec3(0.0);
	EMI = k * (0.92 + 0.10 * heat * beat * 0.5);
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
