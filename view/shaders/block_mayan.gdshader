shader_type spatial;
render_mode cull_disabled, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
#include "mayan.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a its place in its piece
varying flat float turn;
varying flat ivec3 plc;
varying vec3 op;
varying vec3 on;
varying flat float midx;
// Jade, turquoise and red stone, carved deep and rubbed smooth: a feathered snake, a wheel of days, a mask, stepped hooks, a cat's rosettes, bars and dots, a stair to the sun. When a
// row goes the cuts in it light up, its stones turn over one after the other, as in a lock, and sink into the wall.
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	plc = block_place(inst.a);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	vec3 mid = MODEL_MATRIX[3].xyz, v = block_weld(VERTEX, op);
	midx = mid.x;
	if (dying > 0.5) {
		float k = max(bk2.y - 0.22 - 0.018 * abs(midx), 0.0), n = k * 7.5, a = 1.5708 * (floor(n) + smoothstep(0.35, 0.9, fract(n))); a = min(a, 4.7124);
		v = vec3(v.x, v.y * cos(a) - v.z * sin(a), v.y * sin(a) + v.z * cos(a)); bn = vec3(bn.x, bn.y * cos(a) - bn.z * sin(a), bn.y * sin(a) + bn.z * cos(a));
		v *= mix(1.0, 0.86, smoothstep(0.0, 0.05, k)) * (1.0 - smoothstep(0.50, 0.66, k)); v.z += 0.55 * smoothstep(0.0, 0.1, k) - 3.0 * smoothstep(0.44, 0.66, k);
	}
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	bk_light.a = 0.0;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}
float up(float d, float w) { return smoothstep(w, -w, d); }
vec2 ax(vec2 p) { return bk_has(bk.y, 1) || bk_has(bk.y, 2) ? vec2(p.y, p.x) : p; }
// how high the stone stands, 0 in a cut, 1 at its face
float carve(vec2 p, vec2 c4) {
	const float W = 0.028;
	if (bk_kind == 0) {                                               // I: a snake with feathers, its head at the first block
		if (plc.x == 0) { vec2 s = bk_has(bk.y, 1) ? vec2(0.0, 1.0) : (bk_has(bk.y, 2) ? vec2(0.0, -1.0) : (bk_has(bk.y, 4) ? vec2(-1.0, 0.0) : vec2(1.0, 0.0))), q = vec2(-dot(p, s), abs(dot(p, vec2(-s.y, s.x)))); float d = my_box(q - vec2(0.02, 0.0), vec2(0.36, 0.30 - 0.10 * smoothstep(0.0, 0.4, q.x)), 0.14), h = up(d, W); h -= 0.75 * up(abs(length(q - vec2(-0.02, 0.17)) - 0.095) - 0.018, 0.02); h -= 0.7 * up(my_seg(q, vec2(0.12, 0.02), vec2(0.40, 0.09)) - 0.012, 0.02); return h; }
		vec2 q = ax(p); float v = abs(q.y), f = abs(fract(q.x * 3.0 + v * 1.1) - 0.5) / 3.0; float h = up(v - 0.17, W) * (1.0 - 0.7 * up(0.028 - abs(abs(fract(q.x * 2.0) - 0.5) * 0.5 + v * 0.75 - 0.135), 0.012) * 0.0 - 0.75 * up(abs(max(abs(fract(q.x * 2.0) - 0.5) * 0.5, 0.0) + v * 0.9 - 0.15) - 0.014, 0.016)); h = max(h, up(max(v - 0.40, 0.205 - v), W) * (1.0 - 0.8 * up(0.022 - f, 0.014)) * 0.80); return h;
	}
	if (bk_kind == 1) {                                               // O: a wheel of days over all four
		float S = bk.y > 0.5 ? 1.0 : 2.0; vec2 c = c4 * S; float r = length(c), a = atan(c.x, c.y) / 6.2832, h = up(r - 0.88, W * S);
		h -= 0.8 * up(abs(r - 0.62) - 0.022, 0.02) + 0.8 * up(abs(r - 0.33) - 0.022, 0.02); if (r > 0.64) { float f = abs(fract(a * 16.0) - 0.5) / 16.0 * 6.2832 * r; h -= 0.75 * up(abs(f - (0.86 - r) * 0.5) - 0.018, 0.018); }
		else if (r > 0.35) { float n = floor(a * 8.0), f = fract(a * 8.0) - 0.5; h -= 0.7 * up(0.5 / 8.0 * 6.2832 * r - abs(f) / 8.0 * 6.2832 * r - 0.016, 0.016); vec2 q = vec2(f / 8.0 * 6.2832 * r, r - 0.478); h -= 0.75 * (mod(n + 8.0, 2.0) < 0.5 ? up(length(q) - 0.052, 0.02) : up(min(my_box(q - vec2(0.0, 0.035), vec2(0.085, 0.020), 0.01), my_box(q + vec2(0.0, 0.035), vec2(0.085, 0.020), 0.01)), 0.015)); }
		else { vec2 q = vec2(abs(c.x), c.y); h -= 0.8 * (up(length(q - vec2(0.115, 0.06)) - 0.048, 0.016) + up(my_box(c - vec2(0.0, -0.13), vec2(0.115, 0.032), 0.02), 0.016) + up(my_seg(c, vec2(0.0, 0.05), vec2(0.0, -0.04)) - 0.014, 0.012)); }
		vec2 k = abs(c) - 0.80; h = max(h, up(length(k) - 0.085, 0.03)); return h;
	}
	if (bk_kind == 2) {                                               // T: a mask, its ears, what it wears
		if (plc.x == 1) { vec2 q = vec2(abs(p.x), p.y); float h = up(my_box(p, vec2(0.44, 0.42), 0.12), W); h -= 0.85 * up(my_box(q - vec2(0.20, 0.09), vec2(0.115, 0.070), 0.03), 0.018); h = max(h, up(length(q - vec2(0.18, 0.09)) - 0.045, 0.016)); h -= 0.8 * up(my_box(p - vec2(0.0, -0.25), vec2(0.22, 0.070), 0.03), 0.018); h = max(h, 0.9 * up(my_box(vec2(abs(fract(p.x * 7.0) - 0.5) / 7.0, p.y + 0.215), vec2(0.045, 0.040), 0.01), 0.014) * step(abs(p.x), 0.18)); h -= 0.6 * up(abs(my_seg(p, vec2(0.0, 0.16), vec2(0.0, -0.06)) - 0.075) - 0.014, 0.014) * step(-0.15, p.y); h -= 0.6 * up(abs(p.y - 0.255) - 0.014, 0.014); return h; }
		if (plc.x == 0) { float r = length(p); return up(r - 0.40, W) - 0.8 * up(abs(r - 0.25) - 0.022, 0.02) - 0.7 * up(r - 0.075, 0.02); }
		vec2 q = ax(p); float r = length(p), h = up(my_box(p, vec2(0.42), 0.10), W); if (abs(q.y) < 0.42) h -= 0.75 * up(abs(abs(fract(q.y * 3.6) - 0.5) / 3.6 - 0.125) - 0.016, 0.014); h -= 0.7 * up(abs(r - 0.18) - 0.02, 0.018); return h;
	}
	if (bk_kind == 3) { vec2 q = (plc.x & 1) == 0 ? p : -p; float h = up(my_box(p, vec2(0.45), 0.06), W); float d = abs(my_box(q - vec2(0.02, 0.02), vec2(0.30), 0.02)) - 0.040; d = max(d, -my_box(q - vec2(-0.30, -0.16), vec2(0.10, 0.09), 0.0)); d = min(d, my_box(q - vec2(-0.10, -0.115), vec2(0.18, 0.040), 0.0)); d = min(d, my_box(q - vec2(0.06, -0.02), vec2(0.040, 0.13), 0.0)); return h - 0.85 * up(d, 0.018); }      // S: hooks
	if (bk_kind == 4) { float h = up(my_box(p, vec2(0.45), 0.10), W); for (int i = 0; i < 4; i++) { vec2 o = vec2((i & 1) == 0 ? -0.22 : 0.22, i < 2 ? -0.22 : 0.22) + 0.035 * vec2(sin(float(i) * 3.0 + float(plc.x) * 2.0), cos(float(i) * 5.0 + float(plc.x))), q = p - o; float r = length(q), a = atan(q.y, q.x) + float(i + plc.x); h -= 0.8 * up(max(abs(r - 0.135) - 0.034, 0.030 - abs(fract(a * 0.4775) - 0.5) * r * 2.1), 0.016) + 0.7 * up(r - 0.045, 0.016); } return h; }      // Z: a cat's coat
	if (bk_kind == 5) return up(my_box(p, vec2(0.44), 0.14), W) - 0.85 * up(my_sign((plc.x & 1) == 0 ? 1 : 0, p), 0.018);                // J: bars and dots, a shell
	vec2 q = p; return up(my_box(p, vec2(0.45), 0.08), W) - 0.85 * up(my_sign(plc.x == 0 ? 5 : 3, q), 0.018);                             // L: a stair to the sun
}
void fragment() {
	vec3 col = inst.rgb;
	float px = fwidth(op.x) + fwidth(op.y);
	vec2 tq = op.xy + bk_org.xy;
	vec3 bq = block_in(op);
	vec2 a = abs(bq.xy);
	const float K = 0.40;
	float e = min(a.x, a.y) > K ? K + length(a - K) : max(a.x, a.y);
	vec2 rn = min(a.x, a.y) > K ? normalize(sign(bq.xy) * (a - K)) : (a.x > a.y ? vec2(sign(bq.x), 0.0) : vec2(0.0, sign(bq.y)));
	vec3 l = normalize(vec3(-0.54, 0.62, 0.56));
	// polished stone: clouds in it, pale veins, dark flecks
	float cl = vnoise(tq * 1.7 + float(bk_kind) * 9.0) * 0.55 + vnoise(tq * 4.3) * 0.30 + vnoise(tq * 11.0) * 0.15;
	vec3 st = mix(col * 0.66 + col * col * 0.10, col * 1.10 + 0.015, smoothstep(0.25, 0.75, cl)); st = mix(st, mix(col, vec3(1.0, 0.97, 0.88), 0.5), smoothstep(0.028, 0.0, abs(vnoise(tq * 2.1 + 17.0) - 0.52)) * 0.45); st *= 1.0 - 0.4 * smoothstep(0.70, 0.80, vnoise(tq * 8.0 + 5.0));
	vec3 c; float cut = 0.0;
	if (abs(on.z) < 0.55 && dying < 0.5) c = st * (on.y > 0.5 ? 0.95 : 0.34);
	else if (on.z < -0.5 || abs(on.z) < 0.55) c = st * 0.55;
	else {
		vec2 c4 = op.xy - vec2(bk_has(bk.y, 8) ? 0.5 : (bk_has(bk.y, 4) ? -0.5 : 0.0), bk_has(bk.y, 1) ? 0.5 : (bk_has(bk.y, 2) ? -0.5 : 0.0));
		const float EP = 0.013; float h = carve(op.xy, c4); vec2 g = vec2(carve(op.xy + vec2(EP, 0.0), c4 + vec2(EP, 0.0)) - h, carve(op.xy + vec2(0.0, EP), c4 + vec2(0.0, EP)) - h) / EP;
		cut = 1.0 - clamp(h, 0.0, 1.0);
		float bev = smoothstep(0.44, 0.492, e);
		vec3 n = normalize(vec3(-g * 0.080 + rn * bev * 1.7 + 0.10 * (vec2(vnoise(tq * 6.0), vnoise(tq * 6.0 + 31.0)) - 0.5), 1.0));
		c = st * (0.26 + 1.12 * max(dot(n, l), 0.0)) * mix(1.0, 0.30, cut);
		float hv = max(dot(n, normalize(vec3(-0.34 + 0.05 * sin(clock * 0.4), 0.46, 0.82))), 0.0); c += (vec3(1.0, 0.96, 0.84) * 0.5 + col * 0.3) * (pow(hv, 40.0) * 0.55 + pow(hv, 7.0) * 0.06) * (1.0 - cut * 0.8);
		c *= 1.0 - 0.80 * smoothstep(0.462, 0.490, e);
		// the cuts warm up with the energy
		c += mix(col, vec3(1.0, 0.85, 0.5), 0.35) * cut * (1.0 - bev) * (0.10 * heat + 0.22 * max(heat - 1.0, 0.0) * (0.3 + beat)) * (0.7 + 0.3 * sin(tq.x + tq.y - clock * 2.0));
		if (dying > 0.5) c += mix(vec3(0.35, 1.0, 0.82), vec3(1.0, 0.95, 0.75), 0.3) * cut * (1.0 - bev) * 1.7 * smoothstep(0.0, 0.10, bk2.y - 0.012 * abs(midx));
	}
	if (dying > 0.5) c += vec3(0.20, 0.80, 0.62) * 0.18;
	c *= 1.0 + 0.10 * piece;
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) {
		float g = fbm(tq * 3.0 + vec2(0.0, -clock * 2.4)) + e * 0.6;
		c = mix(c, mix(vec3(1.0, 0.24, 0.04), vec3(1.0, 0.80, 0.30), max(smoothstep(0.55, 0.9, g), cut)) * (1.05 + 0.3 * sin(clock * 14.0)), ar * max(smoothstep(0.42, 0.60, g), cut * 0.9));
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = c, emi = vec3(0.0);
	block_end(alb, emi, op, on);
	ALBEDO = alb + emi;
}
