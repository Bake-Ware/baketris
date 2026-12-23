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
// Pieces of film with something in them: a backbone, a skull, a hip that was mended, ribs, a forearm, a thigh, a finger; the flesh round it a faint shape in its colour.
// The tube flashes over a cleared row: only the bones are left, they rattle, jump, and fall out of the picture.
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
		float h = bk_h(inst.a * 3.0 + midx * 0.37), k = max(bk2.y - 0.20 - 0.10 * h, 0.0), t = k * 1.2, a = 0.35 * sin(bk2.y * 70.0 + h * 9.0) * smoothstep(0.10, 0.2, bk2.y) * (1.0 - smoothstep(0.0, 0.3, k)) + (h - 0.5) * 16.0 * t;
		v = vec3(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a), v.z) * (1.0 - smoothstep(0.62, 0.78, k)) + vec3((h - 0.5) * 7.0 * t, (6.0 + 5.0 * fract(h * 7.0)) * t - 25.0 * t * t, 1.4 * smoothstep(0.0, 0.15, k));
	}
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	bk_light.a = 0.0;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}
float seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
// how much a bone stops: its rim most, as a tube does
float bone(float d, float r) { float q = d / r; return q >= 1.0 ? 0.0 : smoothstep(1.0, 0.88, q) * (0.40 + 0.18 * sqrt(1.0 - q * q) + 0.42 * smoothstep(0.30, 0.86, q)); }
float full(float d, float r) { float q = d / r; return q >= 1.0 ? 0.0 : smoothstep(1.0, 0.75, q) * (0.55 + 0.35 * sqrt(1.0 - q * q)); }
// along the piece: across it, along it (0 in the middle of the block), 1 where it ends here and u grows to the end
vec3 path(vec2 p) {
	int a = int(bk.y + 0.5) & 15, n = (a & 1) + ((a >> 1) & 1) + ((a >> 2) & 1) + ((a >> 3) & 1);
	if (n == 2 && (a & 3) != 0 && (a & 12) != 0) { vec2 c = vec2((a & 8) != 0 ? 0.5 : -0.5, (a & 1) != 0 ? 0.5 : -0.5), q = p - c; return vec3(length(q) - 0.5, atan(abs(q.y), abs(q.x)) / 1.5708 - 0.5, 0.0); }
	if (n == 1) { if ((a & 1) != 0) return vec3(p.x, -p.y, 1.0); if ((a & 2) != 0) return vec3(p.x, p.y, 1.0); if ((a & 4) != 0) return vec3(p.y, p.x, 1.0); return vec3(p.y, -p.x, 1.0); }
	if (n == 0) return vec3(p.y, p.x, 2.0);
	return (a & 3) != 0 ? vec3(p.x, p.y, 0.0) : vec3(p.y, p.x, 0.0);
}
// what is in it: x how much bone, y how much metal
vec2 inside(vec2 p) {
	vec3 w = path(p); float v = w.x, u = w.y, e = w.z, D = 0.0, M = 0.0;
	if (bk_kind == 0) {                                                 // I: a backbone
		float q = (fract(u * 2.0) - 0.5) * 0.5, av = abs(v); vec2 b = vec2(max(av - 0.115 + 0.12 * q * q * 8.0, 0.0), max(abs(q) - 0.120, 0.0)); D = bone(length(b), 0.075) * 0.85; if (av < 0.13 && abs(q) < 0.14) D = max(D, 0.42);
		D += bone(seg(vec2(av, q), vec2(0.15, 0.03), vec2(0.36, -0.03)), 0.050) * 0.65 + full(length(vec2(v * 1.5, q + 0.02)), 0.075) * 0.55;
	} else if (bk_kind == 1) {                                          // O: a skull
		vec2 c = p - vec2(bk_has(bk.y, 8) ? 0.5 : (bk_has(bk.y, 4) ? -0.5 : 0.0), bk_has(bk.y, 1) ? 0.5 : (bk_has(bk.y, 2) ? -0.5 : 0.0)); if (bk.y < 0.5) c *= 2.0; vec2 a = vec2(abs(c.x), c.y);
		float cr = length((c - vec2(0.0, 0.17)) * vec2(1.02, 1.0)), ch = max(a.x - 0.36 + 0.10 * smoothstep(-0.4, -0.75, c.y), max(c.y + 0.15, -0.74 - c.y)); D = bone(cr, 0.64) * 0.95; if (ch < 0.0) D = max(D, 0.55 + 0.35 * smoothstep(-0.10, 0.0, ch));
		float ey = length((a - vec2(0.255, 0.06)) * vec2(0.95, 1.05)); D = mix(D, 0.10, smoothstep(0.205, 0.17, ey)); D += 0.35 * smoothstep(0.05, 0.0, abs(ey - 0.205)); D = mix(D, 0.12, smoothstep(0.02, -0.02, max(a.x * 1.5 + (c.y + 0.10) * 0.8 - 0.10, -0.31 - c.y)));
		if (c.y < -0.36 && c.y > -0.62 && a.x < 0.30) D = mix(0.98, 0.20, max(smoothstep(0.030, 0.012, abs(c.y + 0.49)), smoothstep(0.40, 0.48, abs(fract(c.x * 8.0) - 0.5)))); if (cr < 0.6 && c.y > 0.32) D += 0.10 * smoothstep(0.03, 0.0, abs(vnoise(c * 4.0 + 3.0) - 0.5));
	} else if (bk_kind == 2) {                                          // T: a hip, mended with a plate and screws
		float d = block_spine(p), l = length(p); int a = int(bk.y + 0.5) & 15, n = (a & 1) + ((a >> 1) & 1) + ((a >> 2) & 1) + ((a >> 3) & 1);
		if (n == 3) { D = bone(d, 0.135) * 0.9 * smoothstep(0.17, 0.24, l) + bone(l, 0.27) * 0.9; bool up_ = (a & 3) == 3; vec2 q = up_ ? p.yx : p; M = smoothstep(0.015, -0.015, length(vec2(max(abs(q.x) - 0.33, 0.0), q.y)) - 0.075); for (int i = -1; i <= 1; i++) { vec2 s = q - vec2(0.25 * float(i), 0.0); M = max(M, smoothstep(0.01, -0.01, max(abs(s.x) - 0.022 - 0.012 * step(0.5, fract(s.y * 16.0)), max(s.y - 0.0, -s.y - 0.24)))); M -= 0.75 * smoothstep(0.034, 0.022, length(s)); } }
		else { D = bone(abs(v), 0.125 + 0.07 * smoothstep(0.05, 0.33, u * step(0.5, e)) + 0.0) * step(u * step(0.5, e), 0.30); if (e > 0.5) D = max(D, bone(length(vec2(abs(v) - 0.10, u - 0.27)), 0.150)); }
	} else if (bk_kind == 3) {                                          // S: ribs on their spine
		float av = abs(v), q = abs(fract((u + av * av * 1.1) * 3.0) - 0.5) / 3.0; D = bone(q, 0.062) * smoothstep(0.44, 0.38, av) * smoothstep(0.03, 0.10, av) * 0.92; float s = (fract(u * 3.0 + 0.5) - 0.5) / 3.0; D = max(D, bone(length(vec2(v, max(abs(s) - 0.06, 0.0))), 0.095)); if (e > 0.5 && u > 0.40) D *= 0.0;
	} else if (bk_kind == 4) {                                          // Z: two bones side by side
		float nar = smoothstep(0.05, 0.40, u) * step(0.5, e); D = bone(abs(v - 0.155 + 0.05 * nar), 0.082 + 0.035 * nar) + bone(abs(v + 0.150 - 0.05 * nar), 0.066 + 0.045 * nar); if (e > 0.5) D *= smoothstep(0.42, 0.36, u); 
	} else if (bk_kind == 5) {                                          // J: a thigh bone
		float fl = smoothstep(0.0, 0.32, u) * step(0.5, e); D = bone(abs(v), 0.140 + 0.06 * fl); if (e > 0.5) { D *= smoothstep(0.34, 0.26, u); D = max(D, bone(length(vec2(abs(v) - 0.125, u - 0.23)), 0.175)); }
	} else {                                                            // L: a finger, joint by joint
		float t = abs(u) / 0.44, r = 0.088 + 0.085 * pow(min(t, 1.0), 2.5); if (e > 0.5 && u > 0.0) r = mix(0.10, 0.145, smoothstep(0.30, 0.40, u)) - 0.10 * smoothstep(0.0, 0.25, u) * smoothstep(0.40, 0.25, u); D = bone(length(vec2(v, max(abs(u) - 0.36, 0.0) * 1.7)), r) * step(abs(u), 0.47);
	}
	return vec2(clamp(D, 0.0, 1.1), clamp(M, 0.0, 1.0));
}
void fragment() {
	vec3 col = inst.rgb;
	vec2 tq = op.xy + bk_org.xy;
	vec3 bq = block_in(op);
	vec2 a = abs(bq.xy); float rim = min(a.x, a.y) > 0.36 ? 0.36 + length(a - 0.36) : max(a.x, a.y), px = fwidth(op.x) + fwidth(op.y);
	vec3 c;
	if (abs(on.z) < 0.55) { if (dying > 0.5) discard; c = mix(col, vec3(0.6, 0.9, 1.0), 0.25) * (on.y > 0.5 ? 0.55 : 0.12); }
	else {
		vec2 i = inside(op.xy);
		float bt = pow(0.5 + 0.5 * sin(clock * 2.2 + heat_t * 0.8 - tq.y * 0.35), 6.0);
		float flesh = smoothstep(0.485, 0.30, rim) * (0.80 + 0.35 * vnoise(tq * 2.2)) * (1.0 + 0.25 * bt + 0.2 * heat * beat);
		vec3 film = col * col * 0.05 + col * 0.030 + vec3(0.002, 0.006, 0.012);
		c = film + col * flesh * (0.125 + 0.04 * vnoise(tq * 5.0));
		float D = i.x * (0.88 + 0.16 * vnoise(tq * 9.0));
		c += mix(col, vec3(0.86, 0.97, 1.0), 0.10 + 0.55 * D * D) * D * (0.98 + 0.20 * bt * heat);
		c = mix(c, vec3(1.25, 1.35, 1.40), i.y * 0.95);
		float edge = smoothstep(0.026 + px, 0.010, abs(rim - 0.462)); c += mix(col, vec3(1.0), 0.15) * edge * 0.55; c *= 1.0 - 0.80 * smoothstep(0.478, 0.492, rim);
		// the light behind it wanders, and grains of film
		float sw = fract(tq.y * 0.06 - tq.x * 0.02 - clock * 0.10); c *= 1.0 + 0.55 * exp(-sw * 12.0) + 0.14 * (ihash(floor(tq * 40.0) + floor(clock * 10.0)) - 0.5);
		if (dying > 0.5) {
			float k = bk2.y, fl = smoothstep(0.0, 0.06, k) * exp(-max(k - 0.06, 0.0) * 16.0); if (k > 0.13 && i.x < 0.16 && i.y < 0.3) discard;
			c = k > 0.13 ? mix(col, vec3(0.90, 0.98, 1.0), 0.55) * (0.35 + 0.95 * i.x) + vec3(1.0) * i.y : c; c += vec3(0.85, 0.97, 1.0) * fl * 2.2;
		}
	}
	c *= 1.0 + 0.30 * piece;
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) { float g = dot(c, vec3(0.3, 0.6, 0.1)); c = mix(c, mix(vec3(0.9, 0.12, 0.02), vec3(1.0, 0.85, 0.45), clamp(g * 1.4, 0.0, 1.0)) * (0.45 + 1.1 * g) * (1.1 + 0.25 * sin(clock * 14.0)), ar * 0.85); }
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = c * 0.25, emi = c * 0.75;
	block_end(alb, emi, op, on);
	ALBEDO = alb + emi;
}
