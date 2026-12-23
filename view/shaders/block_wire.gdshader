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
varying vec3 ray;             // from the eye to here, in its own axes
// Drawings of solid things, nothing but their edges: the front ones bright, the back ones faint behind them (where the eye really has them), a line from corner to corner.
// Between them it is nearly black. Each kind has a small mark of its own in thin lines; a beam draws them again and again. A cleared row is traced once more, turns as a model does on such a screen, and falls away to the vanishing point.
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
	ray = ((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD) * mat3(MODEL_MATRIX);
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
	float lw = 0.021, r, fill = 0.0, pat = 9.0, node = 9.0, far = 9.0, tie = 9.0;
	bool solid_ = dying > 0.5 || bk.y < 0.5;
	if (abs(on.z) > 0.55) {
		vec2 a = abs(bq.xy); r = max(a.x, a.y);
		// its back, as deep as it is and a little deeper: drawn towards the middle of the picture, and smaller
		vec2 sh = clamp(ray.xy / max(-ray.z, 0.01) * 1.5, vec2(-0.12), vec2(0.12)) * step(ray.z, 0.0);
		vec3 bp = vec3(op.xy + sh, op.z);
		vec2 fb = abs(solid_ ? bp.xy : block_in(bp).xy);
		far = abs(max(fb.x, fb.y) - 0.300);
		// from each corner of the front one to the same corner of the back one, where the outline turns
		vec2 sg = vec2(op.x > 0.0 ? 1.0 : -1.0, op.y > 0.0 ? 1.0 : -1.0);
		bool jx = bk_has(bk.y, op.x > 0.0 ? 8 : 4), jy = bk_has(bk.y, op.y > 0.0 ? 1 : 2);
		bool full = bk_has(bk2.x, (op.y > 0.0 ? 1 : 4) * (op.x > 0.0 ? 2 : 1));
		if (solid_ || (!jx && !jy) || (jx && jy && !full)) {
			vec2 p0 = sg * 0.455, p1 = sg * 0.300 - sh, d = p1 - p0;
			tie = length(op.xy - p0 - d * clamp(dot(op.xy - p0, d) / dot(d, d), 0.0, 1.0));
			vec2 c = abs(op.xy - p0);
			node = max(c.x, c.y) - 0.030;
		}
		// the mark of its kind, small, in the middle of each block
		vec2 m = op.xy + sh * 0.5; vec2 am = abs(m); float ml = length(m);
		if (bk_kind == 0) pat = max(min(am.x, am.y), ml - 0.11);
		else if (bk_kind == 1) pat = abs(ml - 0.10);
		else if (bk_kind == 2) pat = max(abs(am.x - am.y) * 0.7071, ml - 0.11);
		else if (bk_kind == 3) pat = abs(max(am.x, am.y) - 0.085);
		else if (bk_kind == 4) pat = abs(max(am.x * 0.866 + m.y * 0.5, -m.y) - 0.065);
		else if (bk_kind == 5) pat = abs(am.x + am.y - 0.11);
		else pat = max(am.y, am.x - 0.11);
		fill = 0.007;
	} else { vec2 a = abs(on.y) > 0.5 ? vec2(bq.x, op.z) : vec2(bq.y, op.z); a = abs(a); r = max(a.x, a.y); fill = 0.005; }
	float line = smoothstep(lw + px, lw * 0.5, abs(r - 0.455)), halo = exp(-abs(r - 0.455) * 26.0);
	float in_ = smoothstep(0.008 + px, 0.003, pat), back_ = max(smoothstep(0.009 + px, 0.004, far), smoothstep(0.008 + px, 0.003, tie) * 0.8);
	vec3 hot = mix(col, vec3(1.0), 0.16);
	// the beam that draws them
	float sw = fract((tq.y * 0.9 + tq.x * 0.12) * 0.075 + clock * 0.21 + heat_t * 0.02), beam = exp(-sw * 9.0) + 0.6 * smoothstep(0.985, 1.0, sw);
	if (piece > 0.5) beam = exp(-fract(op.y * 0.45 + tq.y * 0.2 + clock * 0.9) * 4.0);
	float am = 1.0 + 0.10 * heat * beat + 0.55 * beam;
	vec3 c = col * fill * (1.0 + 1.5 * beam);
	c += col * in_ * (0.26 + 0.14 * heat * (0.4 + 0.6 * beat) + 0.4 * beam);
	c += col * back_ * (0.46 + 0.10 * heat + 0.35 * beam) * step(r, 0.45);
	c += col * (halo * 0.17 + exp(-abs(r - 0.455) * 70.0) * 0.30) * am;
	c = mix(c, hot * am * 1.35, line);
	c = mix(c, vec3(1.0) * (0.8 + 0.4 * beam), smoothstep(px, -px, node));
	if (dying > 0.5) {
		float k = bk2.y, x = (midx + op.x + 5.5) / 11.0, hd = x - k / 0.30;             // the pen goes over it
		float tr = smoothstep(0.02, -0.02, hd), solid = max(max(line, max(in_, back_) * 0.8), smoothstep(px, -px, node));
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
