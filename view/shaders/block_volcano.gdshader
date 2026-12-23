shader_type spatial;
render_mode cull_back, fog_disabled;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
#include "relief.gdshaderinc"
#include "volcano_mask.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a a seed
varying flat float turn;
varying vec4 op_;
#define op op_.xyz
#define hotk op_.w      // a cleared one: how long since it began to go
// Logs carved by hand and painted: every piece has a face on its head, a face of its colour's own, and its colour's carving down the
// rest of it. Rope holds its blocks together. There is fire inside: the eyes know how the game goes.
// A row erupts, from its middle outwards: it cracks, glows, and is thrown into the air as the mountain throws its stones.
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	RELIEF_ON(bn);
	RELIEF_AXES;
	vec3 at = MODEL_MATRIX[3].xyz;
	turn = morph_glow(at);
	hotk = 0.0;
	if (dying > 0.5) {
		float x = abs(at.x) / 5.0;
		float k = max(bk2.y - 0.20 * x, 0.0) / 0.80;
		hotk = k;
		float r1 = bk_h(CUSTOM0.w + inst.a * 7.0 + 0.13), r2 = bk_h(CUSTOM0.w * 1.7 + inst.a * 3.0 + 0.71), r3 = bk_h(CUSTOM0.w * 2.3 + inst.a * 5.0 + 0.37);
		float swell = smoothstep(0.0, 0.20, k);
		float t = max(k - 0.18 - 0.07 * r3, 0.0) * 1.15;
		vec3 c = CUSTOM0.xyz, q = VERTEX - c;
		mat3 m = bk_rot(normalize(vec3(r1, r2, r3) - 0.5 + 0.001), t * (6.0 + 9.0 * r1));
		float s = 1.0 - smoothstep(0.62, 1.0, k);
		vec3 go = vec3((c.x * 5.0 + (r1 - 0.5) * 7.0 + at.x * 0.5) * t, (13.0 + 12.0 * r2) * t - 24.0 * t * t, (2.0 + 7.0 * r3) * t);
		VERTEX = c * (1.0 + 0.22 * swell) + go + m * (q * s) + vec3(sin(k * 90.0 + r1 * 9.0), cos(k * 83.0 + r2 * 9.0), 0.0) * 0.03 * swell * step(t, 0.0);
		bn = normalize(m * bn);
	}
	VERTEX = morph_shape(block_weld(VERTEX, op), at);
	NORMAL = bn;
	bk_light.a = CUSTOM1.x * dying;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}
vec2 carved(vec2 p, bool face, bool up, vec2 go) {
	if (face) return face_carved(p, bk_kind);
	return up ? band_carved(p.y + go.y, p.x, bk_kind) : band_carved(p.x + go.x, p.y, bk_kind);
}
void fragment() {
	vec3 col = inst.rgb;
	float sd = inst.a * 57.0;
	ivec3 place = block_place(inst.a);
	vec2 tq = face_uv(op + bk_org, on);
	float front = step(0.6, on.z);
	float px = fwidth(op.x) + fwidth(op.y) * 0.5 + 0.0004;
	vec2 p = op.xy;
	vec3 b = body_at(p, 0.13);
	bool has_face = place.x == 0 || bk.y < 0.5 || dying > 0.5;
	bool up = bk_has(bk.y, 1) || bk_has(bk.y, 2);                      // which way its log runs here
	if (bk_has(bk.y, 4) || bk_has(bk.y, 8)) up = up && (place.y & 3) != 0;
	// the wood itself: grain along the log, painted, the paint worn off where it stands proud
	vec2 g = up ? vec2(tq.x, tq.y) : vec2(tq.y, tq.x);
	float grain = vnoise(vec2(g.x * 21.0 + 1.6 * vnoise(g * vec2(2.0, 0.7)), g.y * 1.3)) * 0.6 + vnoise(vec2(g.x * 47.0, g.y * 2.6)) * 0.4;
	vec3 bare = mix(vec3(0.13, 0.055, 0.020), vec3(0.36, 0.17, 0.062), grain);
	float s = 0.86;                                                  // the carving is a little smaller than the block
	vec2 pc = p / s;
	float e = 0.010 + px * 0.35;
	vec2 m0 = carved(pc, has_face, up, floor(bk_org.xy + 0.5));
	float hx = carved(pc + vec2(e, 0.0), has_face, up, floor(bk_org.xy + 0.5)).x, hy = carved(pc + vec2(0.0, e), has_face, up, floor(bk_org.xy + 0.5)).x;
	float in_ = smoothstep(-0.015, -0.055, b.z);                       // inside the rim
	float h = mix(0.8, m0.x, in_);
	vec2 lean = -vec2(hx - m0.x, hy - m0.x) / e * 0.105 * in_ + b.xy * smoothstep(-0.085, 0.0, b.z) * 1.1;
	lean += vec2(up ? 1.0 : 0.0, up ? 0.0 : 1.0) * (grain - 0.5) * 0.25;
	float worn = smoothstep(0.80, 1.05, h + 0.35 * (grain - 0.5) + 0.25 * (vnoise(tq * 3.0) - 0.5));
	vec3 paint = col * (0.72 + 0.42 * grain);
	vec3 c = mix(paint, mix(bare * 1.5, col, 0.42), worn * 0.75);
	c *= mix(0.30, 1.08, smoothstep(0.12, 0.70, h));                      // deep is dark
	float glow = 0.0;
	if (m0.y > 0.5 && in_ > 0.5) {
		if (m0.y < 1.5) c = vec3(0.86, 0.78, 0.60) * (0.70 + 0.36 * grain) * mix(0.75, 1.0, smoothstep(0.3, 0.7, h));
		else { c = vec3(0.018, 0.010, 0.012); glow = 1.0; }
	}
	c = mix(c, bare * 0.45, smoothstep(-0.030, -0.004, b.z) * 0.85);       // its bark at the rim
	// rope round it where one block goes on into the next
	vec2 a = abs(p);
	bool wx = bk_has(bk.y, p.x > 0.0 ? 8 : 4), wy = bk_has(bk.y, p.y > 0.0 ? 1 : 2);
	float rx_ = wx && (a.x > a.y || !wy) ? 0.5 - a.x : 9.0, ry_ = wy && (a.y >= a.x || !wx) ? 0.5 - a.y : 9.0;
	float rd = min(rx_, ry_);
	float rope = smoothstep(0.072 + px, 0.072 - px, rd) * step(b.z, -0.005);
	if (rope > 0.0) {
		float al = rx_ < ry_ ? tq.y : tq.x, ac = (rx_ < ry_ ? tq.x : tq.y);
		ac = fract(ac + 0.5) - 0.5;
		float two = abs(ac) - 0.036;                                     // two turns of it
		float tw = fract(al * 9.0 + ac * 11.0) - 0.5;
		float hr = max(1.0 - pow(two / 0.036, 2.0), 0.0);
		vec3 rc = mix(vec3(0.20, 0.12, 0.055), vec3(0.72, 0.55, 0.32), hr * smoothstep(0.5, 0.2, abs(tw)));
		c = mix(c, rc, rope);
		vec2 across = rx_ < ry_ ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
		lean = mix(lean, across * two / 0.036 * 1.0 + across.yx * tw * 0.9, rope);
		glow *= 1.0 - rope;
	}
	c *= 1.0 - 0.45 * smoothstep(0.12, 0.072, rd) * (1.0 - rope) * step(rd, 1.0);
	vec3 n = normalize(vec3(lean, 1.0));
	if (front < 0.5) {
		float ring = abs(fract(length(op.xy * vec2(1.0, 1.3) + op.z) * 9.0) - 0.5);
		c = mix(col * (0.45 + 0.5 * grain), bare * (0.8 + ring), 0.35);
		c *= 0.72 + 0.28 * step(0.0, on.y);
		glow = 0.0;
	} else NORMAL = RELIEF(n);
	// the fire inside: a dull glow at rest, bright as the energy climbs
	float fl = 0.65 + 0.35 * vnoise(vec2(clock * 4.0 + sd, tq.y * 3.0));
	vec3 fire_c = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.66, 0.16), clamp(heat * 0.28 + 0.2 * fl, 0.0, 1.0));
	vec3 l0 = normalize(vec3(-0.45, 0.62, 0.65));
	float gl = pow(max(dot(n, normalize(l0 + vec3(0.0, 0.0, 1.0))), 0.0), 26.0) * front;
	vec3 EMI = c * (0.13 + 0.05 * heat * beat * 0.5) + vec3(1.0, 0.80, 0.55) * gl * 0.16 + fire_c * glow * fl * (0.10 + 0.34 * heat + 0.45 * mood.x + 0.25 * beat * heat) * (0.55 + 0.45 * step(0.1, p.y * p.y));
	vec3 ALB = c;
	ROUGHNESS = 0.55;
	SPECULAR = 0.45;
	if (dying > 0.5) {                                               // stone on fire: white at first, then red, black as it cools
		float k = hotk;
		float cr = abs(vnoise(op.xy * 6.0 + op.zz * 5.0) + 0.5 * vnoise(op.yx * 13.0) - 0.75);
		vec3 lava = mix(vec3(0.75, 0.055, 0.003), vec3(1.0, 0.36, 0.05), exp(-cr * 9.0)) * mix(1.25, 0.8, smoothstep(0.2, 0.8, k));
		float hot = smoothstep(0.0, 0.14, k);
		float crust = smoothstep(0.55, 1.10, k + cr * 0.7);
		if (bk_light.a > 0.5) { ALB = vec3(0.05, 0.02, 0.01); EMI = lava * (0.4 + 0.6 * hot); }
		else EMI = mix(EMI, lava, hot * (0.35 + 0.65 * exp(-cr * 6.0)));
		ALB = mix(ALB, vec3(0.03, 0.02, 0.02), hot);
		EMI *= 1.0 - 0.75 * crust;
		EMI += vec3(1.0, 0.45, 0.12) * 0.7 * exp(-abs(k - 0.18) * 40.0);
	}
	block_fire(ALB, EMI, tq, sd, smoothstep(-0.3, 0.0, b.z), armed * step(0.9, piece));
	EMI += col * piece * 0.12;
	EMI = mix(EMI, inst.rgb * 1.6 + 0.35, turn * 0.8);
	block_even(ALB, EMI);
	block_end(ALB, EMI, op, on);
	ALBEDO = ALB;
	EMISSION = EMI;
}
