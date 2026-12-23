shader_type spatial;
render_mode cull_disabled, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a its place in its piece
varying flat float turn;
varying vec3 op;
varying vec3 on;
varying flat float midx;
// Drawings of solid things: an outline of light, its corners marked, and inside it the hatching each kind has of its own (strokes, circles, braces, a net, zigzags, nodes,
// contours); a beam draws them again and again. A cleared row is traced once more, turns as a model does on such a screen, and falls away to the vanishing point.
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	vec3 mid = MODEL_MATRIX[3].xyz, v = block_weld(VERTEX, op);
	midx = mid.x;
	if (dying > 0.5) {
		float k = clamp((bk2.y - 0.26 - 0.022 * (midx + 5.0)) / 0.50, 0.0, 1.0), a = k * k * 7.5, b = k * k * 2.4 * (inst.a - 0.3);
		v = vec3(v.x * cos(a) + v.z * sin(a), v.y, v.z * cos(a) - v.x * sin(a)); v = vec3(v.x, v.y * cos(b) - v.z * sin(b), v.y * sin(b) + v.z * cos(b));
		float s = 1.0 + 0.35 * sin(min(k * 3.0, 1.0) * 3.14159) ; s *= 1.0 - smoothstep(0.55, 1.0, k); v = v * s + vec3(midx * 0.35 * k, 1.2 * sin(k * 3.14159), 2.6 * smoothstep(0.0, 0.3, k) - 9.0 * smoothstep(0.45, 1.0, k));
	}
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	bk_light.a = 0.0;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}
float ln(float x, float per) { return abs(fract(x / per) - 0.5) * per; }
void fragment() {
	vec3 col = inst.rgb;
	float px = max(fwidth(op.x), fwidth(op.y)) + 0.0001; if (abs(on.z) < 0.55) px = max(px, fwidth(op.z));
	vec2 tq = op.xy + bk_org.xy;
	vec3 bq = dying > 0.5 ? op : block_in(op);
	float lw = 0.016, r, fill = 0.0, pat = 9.0, node = 9.0;
	if (abs(on.z) > 0.55) {
		vec2 a = abs(bq.xy); r = max(a.x, a.y);
		if (bk_kind == 0) pat = ln((tq.x + tq.y) * 0.7071, 0.25);
		else if (bk_kind == 1) { vec2 c = op.xy - vec2(bk_has(bk.y, 8) ? 0.5 : (bk_has(bk.y, 4) ? -0.5 : 0.0), bk_has(bk.y, 1) ? 0.5 : (bk_has(bk.y, 2) ? -0.5 : 0.0)); float l = length(c); pat = abs(l - 0.62); pat = min(pat, abs(l - 0.40)); pat = min(pat, abs(l - 0.13)); float q = min(abs(c.x), abs(c.y)), al = max(abs(c.x), abs(c.y)); if (al < 0.78 && fract(al * 6.0) < 0.62) pat = min(pat, q); }
		else if (bk_kind == 2) { vec2 t = abs(op.xy); pat = min(abs(t.x - t.y) * 0.7071, abs(max(t.x, t.y) - 0.20)); }
		else if (bk_kind == 3) pat = min(ln(tq.x + 0.125, 0.25), ln(tq.y + 0.125, 0.25));
		else if (bk_kind == 4) pat = ln(tq.y + abs(fract(tq.x * 2.0) - 0.5) * 0.5, 0.25) * 0.8;
		else if (bk_kind == 5) { vec2 g = abs(fract(tq * 2.0) - 0.5) * 0.5; pat = min(abs(length(g) - 0.075), ln((tq.x - tq.y) * 0.7071 + 0.0, 0.7071)); }
		else pat = ln(tq.y + 0.085 * sin(tq.x * 6.2832) + 0.04 * sin(tq.x * 3.1416 + 1.0), 0.20);
		pat += smoothstep(0.33, 0.40, r) * 9.0;                                          // not up to its outline
		vec2 c = abs(op.xy) - 0.448; bool ox = !bk_has(bk.y, op.x > 0.0 ? 8 : 4), oy = !bk_has(bk.y, op.y > 0.0 ? 1 : 2); if (dying > 0.5 || (ox && oy)) node = max(abs(c.x), abs(c.y)) - 0.034;
		// where two of its blocks meet: a hidden line, dashed
		vec2 s = abs(op.xy); float hid = 9.0; if (!ox && s.x > 0.4 && fract(op.y * 5.0 + 0.25) < 0.5) hid = 0.5 - s.x; if (!oy && s.y > 0.4 && fract(op.x * 5.0 + 0.25) < 0.5) hid = min(hid, 0.5 - s.y); if (dying < 0.5 && r < 0.40) pat = min(pat, hid + 0.004);
		fill = 0.13;
	} else { vec2 a = abs(on.y) > 0.5 ? vec2(bq.x, op.z) : vec2(bq.y, op.z); a = abs(a); r = max(a.x, a.y + 0.0); fill = abs(on.y) > 0.5 ? 0.20 : 0.10; }
	float line = smoothstep(lw + px, lw * 0.5, abs(r - 0.455)), halo = exp(-abs(r - 0.455) * 17.0);
	float in_ = smoothstep(0.009 + px, 0.004, pat);
	vec3 hot = mix(col, vec3(1.0), 0.42);
	// the beam that draws them
	float sw = fract((tq.y * 0.9 + tq.x * 0.12) * 0.075 + clock * 0.21 + heat_t * 0.02), beam = exp(-sw * 9.0) + 0.6 * smoothstep(0.985, 1.0, sw);
	if (piece > 0.5) beam = exp(-fract(op.y * 0.45 + tq.y * 0.2 + clock * 0.9) * 4.0);
	float am = 1.0 + 0.10 * heat * beat + 0.55 * beam;
	vec3 c = col * fill * (0.85 + 0.6 * beam);
	c += col * in_ * (0.42 + 0.22 * heat * (0.4 + 0.6 * beat) + 0.4 * beam);
	c += col * halo * 0.30 * am;
	c = mix(c, hot * am * 1.05, line);
	c = mix(c, vec3(1.0) * (0.8 + 0.4 * beam), smoothstep(px, -px, node));
	if (dying > 0.5) {
		float k = bk2.y, x = (midx + op.x + 5.5) / 11.0, hd = x - k / 0.30;             // the pen goes over it
		float tr = smoothstep(0.02, -0.02, hd), solid = max(max(line, in_ * 0.8), smoothstep(px, -px, node));
		if (k > 0.24 && solid < 0.35) discard;
		c = mix(c, vec3(1.0, 0.95, 0.75) * 1.3 * solid + hot * halo * 0.5, tr * smoothstep(0.75, 0.2, k)); c += vec3(1.0, 0.8, 0.4) * exp(-abs(hd) * 30.0) * 1.5 * step(k, 0.32);
	}
	c *= 1.0 + 0.25 * piece;
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) c = mix(c, mix(vec3(1.0, 0.25, 0.03), vec3(1.0, 0.85, 0.4), max(line, in_)) * (0.35 + max(line, in_)) * (1.1 + 0.3 * sin(clock * 14.0)), ar * 0.85);
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = c * 0.2, emi = c * 0.8;
	block_end(alb, emi, op, on);
	ALBEDO = alb + emi;
}
