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
	vec2 fq = face_xy(block_in(op), on);
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec3 n = normalize(NORMAL), vd = normalize(VIEW);
	vec2 p = fp * 2.0 + vd.xy * 0.22;
	float T = (clock * 0.55 + heat_t * 0.35) + inst.a * 7.0;
	float f = fract(T), cy = floor(T);
	float r = length(p), an = atan(p.y, p.x) + cy * 1.3;
	// in each a rocket going off, over and over
	float N = kind == 0 ? 8.0 : kind == 1 ? 12.0 : kind == 2 ? 5.0 : kind == 3 ? 16.0 : kind == 4 ? 6.0 : kind == 5 ? 10.0 : 7.0;
	float R = 0.82 * (1.0 - exp(-f * 4.5));
	if (kind == 2) R *= 0.72 + 0.28 * cos(an * 5.0);
	if (kind == 4) R *= 0.75 + 0.25 * cos(an * 3.0);
	float sg = abs(fract(an * N / 6.2832) - 0.5) / N * 6.2832 * r;
	float tail = smoothstep(R + 0.02, R - 0.03, r) * smoothstep(R * 0.25, R * 0.9, r);
	float ray = exp(-sg * 26.0) * tail;
	float dot_ = exp(-length(vec2(sg, r - R)) * 16.0);
	float ring_ = kind == 3 || kind == 5 ? exp(-abs(r - R * 0.55) * 18.0) * 0.6 : 0.0;
	float fade_ = pow(1.0 - f, 0.8);
	vec3 hot = mix(col, vec3(1.0, 0.95, 0.8), 0.45);
	vec3 k = mix(col * 0.16, col * 0.30, smoothstep(-1.0, 1.0, fq.y * 2.0));
	k += (hot * dot_ * 1.3 + col * ray * 0.9 + hot * ring_) * fade_;
	k += vec3(1.0) * exp(-r * 6.0) * exp(-f * 9.0) * 0.9;
	float tw = step(0.90, ihash(floor(fp * 22.0) + floor(T * 9.0) * 3.0)) * smoothstep(0.35, 0.75, f) * smoothstep(R + 0.1, R * 0.4, r);
	k += hot * tw * 0.7 * (1.0 - f * 0.4);
	// bubbles rising in the glass
	vec2 g = vec2((fp.x + bk_org.x) * 7.0, (fp.y + bk_org.y) * 5.0 - clock * 0.8);
	vec2 gi = floor(g), gf = fract(g) - 0.5;
	float bb = smoothstep(0.05, 0.0, abs(length(gf - (ihash(gi) - 0.5) * 0.5) - 0.13)) * step(0.72, ihash(gi + 5.0));
	k += mix(col, vec3(1.0), 0.6) * bb * 0.30;
	float rim = smoothstep(0.80, 0.98, edge);
	vec3 rf = reflect(-vd, n);
	k += mix(col, vec3(1.0, 0.85, 0.5), 0.35) * rim * 0.70 + vec3(1.0) * smoothstep(0.5, 0.8, rf.y) * 0.12;
	ALB = vec3(0.01);
	ROUGHNESS = 0.1;
	EMI = k * (0.95 + 0.25 * heat * beat * 0.4);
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
