shader_type spatial;
render_mode cull_disabled, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a its place in its piece
varying flat float turn;
varying flat ivec3 plc;
varying vec3 op;
varying vec3 on;
varying flat float midx;
varying float gone;           // a clear: a crumb that flies
// Blocks cut out of the ground, layers of earth and stone, and in each of the seven something else that once lived. A brush goes over a cleared row:
// the earth flies off, what is in it lies clean for a moment, and is carried away.
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	plc = block_place(inst.a);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	gone = 0.0;
	vec3 mid = MODEL_MATRIX[3].xyz;
	midx = mid.x;
	vec3 v = block_weld(VERTEX, op);
	vec2 w = op.xy + bk_org.xy;
	if (dying < 0.5) v += bn * (vnoise(w * 2.3 + op.z * 3.0) - 0.75) * 0.035 * step(0.01, 1.0 - step(0.499, max(abs(op.x), abs(op.y))));      // (hewn, not sawn)
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	bk_light.a = 0.0;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}
float seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
float dome(float d, float r) { float q = clamp(1.0 - d / r, 0.0, 1.0); return sqrt(q * (2.0 - q)); }
vec2 along(vec2 p) { return bk_has(bk.y, 1) || bk_has(bk.y, 2) ? vec2(p.y, p.x) : p; }
// how high the bone stands here, 0 where there is none; for footprints under 0
float fossil(vec2 p, vec2 tq, vec2 c4) {
	if (bk_kind == 0) {                                                  // I: a backbone
		vec2 q = along(p); float h = dome(length(vec2(q.x * 0.72, q.y * 1.15)), 0.21) * (0.85 + 0.15 * cos(q.x * 26.0));
		h = max(h, 0.9 * dome(seg(q, vec2(0.02, 0.10), vec2(0.13, 0.35)), 0.075)); h = max(h, 0.9 * dome(seg(q, vec2(0.02, -0.10), vec2(0.13, -0.35)), 0.075)); return max(h, 0.7 * dome(length(q - vec2(0.36, 0.0)), 0.10));
	}
	if (bk_kind == 1) {                                                  // O: an ammonite over all four
		float S = bk.y > 0.5 ? 0.80 : 0.42, r = length(c4) / S, a = atan(c4.y, c4.x) / 6.2832; if (r > 1.0) return 0.0;
		float t = log(max(r, 0.02)) / 0.62 - a, f = fract(t), n = floor(t) + a; if (r < 0.10) return 0.9 * dome(r, 0.10);
		float w = dome(abs(f - 0.5), 0.52) * (0.72 + 0.28 * abs(sin((n * 6.2832) * 4.5 + f * 0.8))); return w * smoothstep(1.0, 0.93, r);
	}
	if (bk_kind == 2) {                                                  // T: a skull in the middle, teeth round it
		if (plc.x == 1) { vec2 q = p; float h = max(dome(length((q - vec2(0.12, 0.08)) * vec2(1.0, 1.05)), 0.29), 0.92 * dome(seg(q, vec2(0.0, 0.03), vec2(-0.32, -0.04)), 0.15)); h = min(h, 1.0 - 0.95 * dome(length(q - vec2(0.10, 0.10)), 0.105)); h = min(h, 1.0 - 0.8 * dome(length((q - vec2(-0.22, 0.03)) * vec2(1.0, 1.6)), 0.075)); h = max(h, 0.75 * dome(seg(q, vec2(0.14, -0.24), vec2(-0.32, -0.27)), 0.065)); return max(h, 0.7 * step(abs(q.x + 0.14), 0.18) * dome(abs(fract(q.x * 12.0) - 0.5) * 0.09 + max(abs(q.y + 0.17) - 0.03, 0.0), 0.045)); }
		float y = clamp((p.y + 0.30) / 0.62, 0.0, 1.0); return dome(abs(p.x - 0.16 * y * y + 0.03), 0.145 * (1.0 - y * 0.93)) * step(-0.30, p.y) * step(p.y, 0.32);
	}
	if (bk_kind == 3) {                                                  // S: where somebody walked: pressed in
		vec2 q = p - vec2(0.0, -0.06); float h = dome(length(q * vec2(1.0, 0.9)), 0.17); for (int i = -1; i <= 1; i++) { float a = 0.62 * float(i); vec2 e = vec2(sin(a), cos(a)); h = max(h, dome(seg(q, e * 0.12, e * 0.33), 0.085)); } return -h;
	}
	if (bk_kind == 4) {                                                  // Z: a fern
		vec2 q = along(tq); float s = q.y - floor(q.y + 0.5); float st = 0.06 * sin(q.x * 3.0); s -= st; float f = fract(q.x * 6.0 - abs(s) * 2.6) - 0.5; float l = 0.40 - 0.03 * sin(q.x * 9.0);
		return max(0.8 * dome(abs(s), 0.032), 0.75 * dome(abs(f) / 6.0, 0.066) * smoothstep(l, l - 0.13, abs(s)));
	}
	if (bk_kind == 5) {                                                  // J: trilobites
		vec2 q = p; if ((plc.x & 1) == 1) q = -q; float e = length(q * vec2(1.28, 0.95)); float h = dome(e, 0.40) * step(e, 0.40); if (h <= 0.0) return 0.0; float ax_ = smoothstep(0.03, 0.0, abs(abs(q.x) - 0.095)); float ri = q.y < 0.10 ? abs(sin(q.y * 34.0 + abs(q.x) * 6.0)) : 1.0;
		h *= 1.0 - 0.45 * ax_ * step(q.y, 0.26) - 0.35 * (1.0 - ri); h *= 1.0 - 0.5 * smoothstep(0.02, 0.0, abs(q.y - 0.10)); return max(h, 0.95 * dome(length(vec2(abs(q.x) - 0.17, q.y - 0.19)), 0.065));
	}
	vec2 q = along(p); bool end_ = bk.y < 0.5 || (bk_has(bk.y, 1) != bk_has(bk.y, 2) && !(bk_has(bk.y, 4) || bk_has(bk.y, 8))) || (bk_has(bk.y, 4) != bk_has(bk.y, 8) && !(bk_has(bk.y, 1) || bk_has(bk.y, 2)));      // L: long bones
	bool cor = (bk_has(bk.y, 1) || bk_has(bk.y, 2)) && (bk_has(bk.y, 4) || bk_has(bk.y, 8));
	if (cor) return dome(abs(length(p) - 0.22), 0.075) * (0.75 + 0.25 * cos(atan(p.y, p.x) * 9.0));
	float s = bk_has(bk.y, 1) || bk_has(bk.y, 8) ? -1.0 : 1.0; if (!end_) return dome(abs(q.y), 0.10);
	vec2 k = vec2(q.x * s, q.y); float h = dome(seg(k, vec2(-0.6, 0.0), vec2(0.18, 0.0)), 0.10); h = max(h, dome(length(k - vec2(0.24, 0.11)), 0.135)); return max(h, dome(length(k - vec2(0.24, -0.11)), 0.135));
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
	vec3 l = normalize(vec3(-0.56, 0.62, 0.55));
	vec2 c4 = op.xy - vec2(bk_has(bk.y, 8) ? 0.5 : (bk_has(bk.y, 4) ? -0.5 : 0.0), bk_has(bk.y, 1) ? 0.5 : (bk_has(bk.y, 2) ? -0.5 : 0.0));
	// layers of the ground, a little askew
	float ly = tq.y * 2.7 + tq.x * 0.35 + 1.1 * (vnoise(tq * vec2(0.9, 0.5)) - 0.5), li = floor(ly), lf = fract(ly), lh = ihash(vec2(li, float(bk_kind)));
	float gr = vnoise(tq * 9.0) * 0.55 + vnoise(tq * 23.0) * 0.45, gx = vnoise((tq + vec2(0.03, 0.0)) * 9.0) * 0.55 + vnoise((tq + vec2(0.03, 0.0)) * 23.0) * 0.45, gy = vnoise((tq + vec2(0.0, 0.03)) * 9.0) * 0.55 + vnoise((tq + vec2(0.0, 0.03)) * 23.0) * 0.45;
	vec3 earth = mix(col, vec3(0.62, 0.42, 0.24), 0.16) * (0.62 + 0.34 * lh);
	earth = mix(earth, earth * 0.55, smoothstep(0.10, 0.0, lf)); earth *= 0.80 + 0.42 * gr;
	vec2 pq = tq * 4.3, pi_ = floor(pq); float ph = ihash(pi_); float peb = length((pq - pi_ - 0.5 - 0.25 * vec2(sin(ph * 70.0), cos(ph * 50.0))) * vec2(1.0, 1.3)) - 0.10 - 0.12 * fract(ph * 9.0);
	earth = mix(earth, mix(vec3(0.72, 0.64, 0.54), col, 0.4) * (0.7 + 0.4 * ph), smoothstep(px * 3.0, -px * 3.0, peb) * step(ph, 0.30));
	vec3 n = normalize(vec3((gr - gx) * 3.6, (gr - gy) * 3.6, 1.0));
	float chip = e + 0.055 * (vnoise(tq * 5.0 + 9.0) - 0.5), bev = smoothstep(0.405, 0.475, chip);
	n = normalize(n + vec3(rn * bev * 1.5, 0.0));
	vec3 c; float dust = 0.0;
	if (abs(on.z) < 0.55) c = earth * (on.y > 0.5 ? 1.0 : (on.y < -0.5 ? 0.34 : 0.50));
	else {
		// the fossil
		const float EP = 0.012; float h = fossil(op.xy, tq, c4), ah = abs(h); vec2 g = vec2(fossil(op.xy + vec2(EP, 0.0), tq + vec2(EP, 0.0), c4 + vec2(EP, 0.0)) - h, fossil(op.xy + vec2(0.0, EP), tq + vec2(0.0, EP), c4 + vec2(0.0, EP)) - h) / EP;
		float is = smoothstep(0.02, 0.22, ah);
		vec3 bone = mix(vec3(0.97, 0.89, 0.71), col, 0.10) * (0.88 + 0.16 * gr); bone = mix(bone, vec3(0.45, 0.28, 0.14), smoothstep(0.45, 0.1, ah) * 0.55 + smoothstep(0.03, 0.0, abs(vnoise(tq * 4.0 + 30.0) - 0.5)) * 0.35);
		vec3 bn = normalize(vec3(-g * 0.105, 1.0));
		if (h < 0.0) { bone = earth * 0.50; bn = normalize(vec3(-g * 0.14, 1.0)); }
		// round it the earth has been scraped away a little
		float moat = smoothstep(0.0, 0.05, abs(fossil(op.xy + vec2(-0.045, 0.050), tq + vec2(-0.045, 0.050), c4 + vec2(-0.045, 0.050)))) * (1.0 - is); earth *= 1.0 - 0.52 * moat * step(0.0, h);
		c = mix(earth, bone, is * (1.0 - bev));
		n = normalize(mix(n, bn, is));
		c *= 0.34 + 0.92 * max(dot(n, l), 0.0);
		c += vec3(1.0, 0.95, 0.82) * pow(max(dot(n, normalize(vec3(-0.35, 0.5, 0.85))), 0.0), 20.0) * 0.16 * is * step(0.0, h);
		c += mix(col, vec3(1.0, 0.8, 0.4), 0.4) * is * step(0.0, h) * 0.12 * max(heat - 1.0, 0.0) * (0.3 + beat);
		if (dying > 0.5) {                                                // the brush passes from left to right
			float k = bk2.y, wx = midx + op.x, past = (-6.4 + 13.4 * clamp(k / 0.48, 0.0, 1.0)) - wx + 0.7 * (vnoise(vec2(op.y * 9.0, wx * 2.0)) - 0.5);
			float clean = smoothstep(0.0, 0.7, past), off_ = smoothstep(0.62, 0.98, k + 0.10 * (vnoise(tq * 6.0) - 0.5));
			if (is < 0.35 || h < 0.0) { if (ihash(floor(tq * 26.0)) < clean * 1.4 - 0.1) discard; }
			else { c = mix(c, vec3(1.0, 0.94, 0.78) * (0.42 + 0.80 * max(dot(bn, l), 0.0)), clean); c += vec3(1.0, 0.78, 0.36) * clean * (0.10 + 0.5 * smoothstep(0.55, 0.75, k)); if (ihash(floor(tq * 34.0) + 5.0) < off_ * 1.05) discard; }
			c = mix(c, vec3(0.95, 0.76, 0.50), smoothstep(0.6, 0.0, abs(past)) * 0.65);
		}
	}
	if (dying > 0.5 && abs(on.z) < 0.55) { if (bk2.y > 0.10 + 0.04 * (midx + 5.0)) discard; }
	c *= 1.0 + 0.10 * piece;
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) {
		float g = fbm(tq * 3.0 + vec2(0.0, -clock * 2.4)) + e * 0.6;
		c = mix(c, mix(vec3(1.0, 0.24, 0.04), vec3(1.0, 0.80, 0.30), smoothstep(0.55, 0.9, g)) * (1.05 + 0.3 * sin(clock * 14.0)), ar * smoothstep(0.42, 0.60, g));
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = c, emi = vec3(0.0);
	block_end(alb, emi, op, on);
	ALBEDO = alb + emi;
}
