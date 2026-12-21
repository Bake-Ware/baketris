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
	vec2 fp = face_xy(op, on);          // -0.5..0.5 on the face
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec3 n = normalize(NORMAL), vd = normalize(VIEW);
	vec2 p = fp * 2.0;
	float r = length(p), an = atan(p.y, p.x);
	// blown up: shiny, seamed, a valve
	vec3 wh = vec3(0.98, 0.97, 0.93);
	float f = 0.0;
	if (kind == 0) f = step(0.5, fract(p.x * 1.5 + 0.25));
	else if (kind == 1) f = step(0.5, fract(an * 0.955));                                   // a ball
	else if (kind == 2) { float a5 = cos(floor(0.5 + an / 1.2566) * 1.2566 - an); float k5 = abs(mod(an + 0.6283 - 1.5708, 1.2566) - 0.6283); f = step(r, mix(0.62, 0.28, smoothstep(0.0, 0.6283, k5)) + 0.0 * a5); }        // a star
	else if (kind == 3) f = step(abs(p.y - 0.14 * sin(p.x * 7.0)), 0.13) + step(abs(p.y - 0.52 - 0.14 * sin(p.x * 7.0)), 0.07) + step(abs(p.y + 0.52 - 0.14 * sin(p.x * 7.0)), 0.07);          // a wave
	else if (kind == 4) f = step(length(fract(p * 1.6 + 0.5) - 0.5), 0.24);
	else if (kind == 5) { vec2 q = p + vec2(0.0, 0.1); float lf = 0.0; for (int i = 0; i < 5; i++) { float a = -1.2 + float(i) * 0.6; vec2 u = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q; lf = max(lf, step(abs(u.x), 0.11 * sin(clamp(u.y / 0.75, 0.0, 1.0) * 3.14)) * step(0.0, u.y) * step(u.y, 0.75)); } f = lf + step(abs(q.x), 0.05) * step(-0.55, q.y) * step(q.y, 0.0); }        // a palm
	else f = step(abs(r - 0.44), 0.13) * step(0.5, fract(an * 1.273 + 0.25)) + step(abs(abs(r - 0.44) - 0.155), 0.025);             // a ring to float in
	f = min(f, 1.0);
	vec3 k = mix(col, wh, f * 0.88);
	float seam = smoothstep(0.03, 0.01, abs(max(abs(p.x), abs(p.y)) - 0.86));
	float puck = sin((abs(p.x) > abs(p.y) ? p.y : p.x) * 34.0) * smoothstep(0.16, 0.0, abs(max(abs(p.x), abs(p.y)) - 0.88));
	k *= 1.0 - 0.18 * seam + 0.10 * puck;
	float val = length(p - vec2(0.62, -0.62));
	k = mix(k, wh * 0.9, smoothstep(0.13, 0.11, val));
	k = mix(k, vec3(0.5), smoothstep(0.02, 0.0, abs(val - 0.07)));
	vec3 rf = reflect(-vd, n);
	float sky = smoothstep(-0.1, 0.6, rf.y);
	float hl = pow(max(0.0, dot(rf, normalize(vec3(-0.40, 0.65, 0.65)))), 26.0);
	vec2 wq = fp - vec2(-0.22, 0.24);
	float win = smoothstep(0.11, 0.09, length(wq * vec2(0.8, 1.6) * mat2(vec2(0.9, 0.4), vec2(-0.4, 0.9))));
	ALB = k * 0.72;
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
	EMI = k * (0.28 + 0.10 * sky) + vec3(0.6, 0.85, 1.0) * sky * 0.06 + vec3(1.0) * (hl * 0.5 + win * 0.28 * step(0.6, on.z)) + k * 0.07 * heat * beat * 0.5;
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
