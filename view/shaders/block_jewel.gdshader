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
	vec3 vd = normalize(VIEW);
	vec3 n = normalize(NORMAL);
	vec2 p = fp * 2.0;
	// each its own cut
	float an = atan(p.y, p.x), r = length(p);
	float N = kind == 0 ? 4.0 : kind == 1 ? 8.0 : kind == 2 ? 6.0 : kind == 3 ? 12.0 : kind == 4 ? 5.0 : kind == 5 ? 3.0 : 10.0;
	float off = kind == 0 ? 0.785 : kind == 1 ? 0.39 : kind == 5 ? 1.57 : kind == 4 ? 1.57 : kind == 2 ? 0.52 : 0.0;
	vec2 q = p;
	if (kind == 5) q.y += 0.12;
	if (kind == 0) q *= vec2(0.92, 0.92);
	an = atan(q.y, q.x) - off;
	r = length(q);
	float seg = 6.28318 / N;
	float a0 = (floor(an / seg + 0.5)) * seg;
	float d = r * cos(an - a0);                            // how far out in the cut's outline
	float R = kind == 5 ? 0.56 : kind == 4 ? 0.74 : kind == 0 ? 0.74 : 0.84;
	float in_ = smoothstep(0.02, -0.02, d - R);
	float u = clamp(d / R, 0.0, 1.0);
	// rows of facets, each a small mirror of its own
	float row = u < 0.52 ? 0.0 : u < 0.78 ? 1.0 : 2.0;
	float sh_ = row == 1.0 ? 0.5 : 0.0;
	float fa = floor(an / seg + 0.5 + sh_);
	float ang = (fa - sh_) * seg + off;
	vec3 fn = row == 0.0 ? vec3(0.0, 0.0, 1.0) : normalize(vec3(cos(ang) * (0.5 + 0.35 * row), sin(ang) * (0.5 + 0.35 * row), 0.8));
	vec3 vl = vec3(vd.x + MODEL_MATRIX[3].x * 0.015, vd.y + MODEL_MATRIX[3].y * 0.015, vd.z);
	vec3 rf = reflect(-normalize(vl), fn);
	// inside: the back of the stone, seen through the front
	vec2 bq = q * 1.35 + rf.xy * 0.5;
	float ba = floor(atan(bq.y, bq.x) / (seg * 0.5) + TIME * 0.06);
	float br = floor(length(bq) * 3.0);
	float fire = ihash(vec2(ba + fa * 3.0, br + row * 5.0 + floor(sd)));
	float tw = 0.5 + 0.5 * sin(TIME * (1.2 + fire * 2.0) * (1.0 + 0.4 * heat) + fire * 40.0 + MODEL_MATRIX[3].x * 1.3 + MODEL_MATRIX[3].y);
	vec3 disp = 0.5 + 0.5 * cos(6.2832 * (fire + rf.x * 0.6 + vec3(0.0, 0.33, 0.67)));
	vec3 k = col * (0.20 + 0.75 * pow(fire, 1.4) + 0.30 * tw * fire);
	k = mix(k, disp * 1.1, pow(tw, 10.0) * step(0.55, fire) * 0.75);
	float spec = pow(clamp(dot(rf, normalize(vec3(-0.35, 0.65, 0.70))), 0.0, 1.0), 10.0);
	k += vec3(1.0) * spec * 0.75 + mix(col, vec3(1.0), 0.5) * smoothstep(0.02, 0.0, abs(u - 0.52)) * 0.25;
	// the gold it is set in
	float g = ifbm(uv * 8.0 + sd);
	vec3 rr = reflect(-vd, n);
	float gl = 0.35 + 0.65 * smoothstep(-0.3, 0.7, rr.y + 0.2 * rr.x) + 0.15 * g;
	vec3 gold = mix(vec3(0.30, 0.13, 0.02), vec3(1.0, 0.76, 0.30), gl * 0.75);
	gold = mix(gold, vec3(1.0, 0.95, 0.75), pow(max(0.0, rr.y), 8.0) * 0.8);
	gold *= 0.75 + 0.25 * step(0.05, abs(fract(max(abs(p.x), abs(p.y)) * 8.0) - 0.5));
	gold = mix(gold * vec3(0.95, 0.72, 0.42), col, 0.22);
	float face = step(0.6, max(abs(on.x), max(abs(on.y), abs(on.z))));
	EMI = mix(gold * 0.45, k, in_ * face) * (0.98 + 0.12 * heat * beat * 0.5);
	ALB = gold * 0.10 * (1.0 - in_);
	// armed: the piece burns
	float a = armed * step(0.9, piece);
	if (a > 0.0) {
		float f = fbm(uv * 3.0 + vec2(sd, -TIME * 3.0));
		vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), f) * (1.2 + 1.6 * pow(edge, 2.0)) * (0.8 + 0.3 * sin(TIME * 14.0));
		EMI = mix(EMI, fire * 0.42, a * (0.45 + 0.45 * f));
		ALB = mix(ALB, vec3(0.25, 0.06, 0.02), a * 0.8);
	}
	EMI += col * piece * 0.10;
	EMI = mix(EMI, inst.rgb * 1.6 + 0.35, turn * 0.8);
	block_end(ALB, EMI, op, on);
	ALBEDO = ALB + EMI;
}
