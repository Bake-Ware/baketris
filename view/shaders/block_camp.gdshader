shader_type spatial;
render_mode cull_disabled, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a its place in its piece
varying flat vec4 pt_;
#define plc ivec3(pt_.xyz)
#define turn pt_.w
varying flat vec3 as_;
#define seed as_.z
#define ax as_.xy      // which way the log here lies; 0,0: it is looked at from its sawn end
varying vec4 op_;
#define op op_.xyz
#define cool op_.w      // a clear: 0 as it was, 1 an ember, 2 gone out
varying vec3 on;
// Firewood: every piece logs laid together: what runs straight lies, where it turns one looks at the sawn end with its rings. Each of the seven another tree.
// Between them it glows, the more the warmer it gets. A clear: they catch fire, fall to embers and go up as sparks.
int bits(float b) { int i = int(b + 0.5); return (i & 1) + ((i >> 1) & 1) + ((i >> 2) & 1) + ((i >> 3) & 1); }
vec2 side(int b) { return b == 1 ? vec2(0.0, 1.0) : (b == 2 ? vec2(0.0, -1.0) : (b == 4 ? vec2(-1.0, 0.0) : vec2(1.0, 0.0))); }
const float R = 0.482;
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	pt_.xyz = vec3(block_place(inst.a));                             // plc
	vec3 bn = NORMAL;
	int own = int(bk.y + 0.5), n = bits(bk.y);
	bool v2 = (own & 3) == 3, h2 = (own & 12) == 12;
	ax = vec2(0.0);
	if (bk_kind != 1 && n > 0) {
		if (h2) ax = vec2(1.0, 0.0);
		else if (v2) ax = vec2(0.0, 1.0);
		else if (n == 1) ax = bk_kind == 2 && plc.x == 0 ? vec2(0.0) : abs(side(own));
		else if (bk_kind == 3 || bk_kind == 4) ax = abs(plc.x == 2 ? side(own & ~plc.y) : side(plc.y));      // (two logs of two)
	}
	op = VERTEX;
	seed = float(plc.z) * 3.7 + float(bk_kind) * 11.0 + float(plc.x) * 1.3;
	vec3 mid = MODEL_MATRIX[3].xyz;
	cool = 0.0;
	vec3 p = VERTEX;
	bool along = dot(ax, ax) > 0.5;
	bool jp = false, jm = false;                                      // does it go on, each way
	if (along) {
		bool mayp = ax.x > 0.5 ? (own & 8) != 0 : (own & 1) != 0, maym = ax.x > 0.5 ? (own & 4) != 0 : (own & 2) != 0;
		jp = mayp; jm = maym;
	}
	if (along) {                                                      // round across, straight along
		vec2 b = vec2(-ax.y, ax.x);
		float s = dot(p.xy, ax), x = dot(p.xy, b), z = p.z;
		float m = max(abs(x), abs(z)), l = max(length(vec2(x, z)), 0.0001);
		float r = R * (1.0 + 0.030 * (vnoise(vec2(atan(x, z) * 1.6 + 9.0, (s + dot(mid.xy, ax)) * 1.4 + seed)) - 0.5) * 2.0);
		vec2 q = vec2(x, z) / l * m / 0.488 * r;
		if (abs(s) > 0.48) s = sign(s) * ((s > 0.0 ? jp : jm) ? 0.5 : 0.478);
		p.xy = ax * s + b * q.x; p.z = q.y;
		if (abs(dot(bn.xy, ax)) < 0.6) bn = normalize(vec3(b * q.x, q.y));
	} else {
		vec2 q = p.xy; float m = max(abs(q.x), abs(q.y)), l = max(length(q), 0.0001);
		float r = R * (1.0 + 0.030 * (vnoise(vec2(atan(q.y, q.x) * 1.6 + 9.0, seed)) - 0.5) * 2.0);
		p.xy = q / l * m / 0.488 * r;
		if (abs(bn.z) < 0.6) bn = normalize(vec3(p.xy, 0.0));
	}
	op = p;
	on = bn;
	vec3 v = p;
	if (dying > 0.5) {
		float r1 = bk_h(CUSTOM0.w + inst.a * 7.0 + 0.13 + mid.x), r2 = bk_h(CUSTOM0.w * 1.7 + inst.a * 3.0 + 0.71 + mid.x), r3 = bk_h(CUSTOM0.w * 2.3 + 0.37 + mid.x);
		float k = bk2.y, t = max(k - 0.20 - 0.22 * r1, 0.0);
		cool = smoothstep(0.0, 0.16, k) + smoothstep(0.55, 1.0, k) * r2;
		vec3 c = CUSTOM0.xyz;
		float s = (1.0 - 0.82 * smoothstep(0.0, 0.18 + 0.2 * r2, t)) * (1.0 - smoothstep(0.78, 1.0, k));
		mat3 q = bk_rot(normalize(vec3(r1 - 0.5, r2 - 0.5, r3 - 0.4)), t * 12.0 * (r1 - 0.3));
		v = c + q * ((v - c) * s);
		v += vec3(0.03 * sin(k * 90.0 + r1 * 9.0) * step(k, 0.3) + (r2 - 0.5) * 3.4 * t + 0.55 * sin(t * 9.0 + r1 * 20.0) * t * 1.6, t * (3.0 + 13.0 * r3) * (0.5 + t), t * 2.4 * r2);
		bn = q * bn;
	}
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	bk_light.a = CUSTOM1.x * dying;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}
void fragment() {
	vec3 col = inst.rgb, n = normalize(on);
	float px = fwidth(op.x) + fwidth(op.y);
	vec2 tq = op.xy + bk_org.xy;
	bool along = dot(ax, ax) > 0.5;
	vec3 cut = mix(vec3(0.95, 0.76, 0.48), col, 0.26), bark = col * 0.62 + col * col * 0.10;
	vec3 c; float crack = 0.0;
	vec2 b = vec2(-ax.y, ax.x);
	bool sawn = along ? abs(dot(n.xy, ax)) > 0.6 : n.z > 0.6;
	if (sawn) {
		vec2 q = along ? vec2(dot(op.xy, b), op.z) : op.xy;
		float r = length(q) / R, a = atan(q.y, q.x);
		float w = r + 0.05 * (vnoise(q * 5.0 + seed) - 0.5) + 0.02 * sin(a * 3.0 + seed);
		float ring = sin(w * 34.0);
		c = cut * (0.86 + 0.13 * ring * (1.0 - smoothstep(0.05, 0.16, px)));
		c = mix(c, cut * cut * 0.75, smoothstep(0.35, 0.0, w) * 0.65);                                   // the heart is darker
		float sp = abs(sin(a * 0.5 * 1.0 + seed)) * r; c = mix(c, vec3(0.10, 0.045, 0.02), smoothstep(0.030 + px * 0.5, 0.010, sp) * step(0.12, r) * step(r, 0.72));      // a split from drying
		c *= 0.93 + 0.12 * vnoise(vec2(q.x * 40.0, q.y * 4.0));                                          // the saw's marks
		c = mix(c, bark * 0.85, smoothstep(0.835 - px, 0.835 + px, w)); c *= 1.0 - 0.45 * smoothstep(0.035, 0.0, abs(w - 0.83));
		c *= 0.80 + 0.30 * smoothstep(-1.0, 1.0, (op.y - op.x) * 2.0) * (along ? 0.6 : 1.0);
		if (bk_kind == 1) { float s = length(op.xy) / R; c = mix(c, col * 0.9, smoothstep(0.07, 0.05, abs(s - 0.60)) * 0.75); }            // O: a mark in paint on each end
	} else {
		float u = along ? dot(tq, ax) : 0.0, v = along ? asin(clamp(dot(op.xy, b) / R, -1.0, 1.0)) : atan(op.y, op.x);
		vec2 g = vec2(u, v);
		float h = 0.5, rough = 1.0;
		c = bark;
		if (bk_kind == 0) {                                                 // I: birch
			c = mix(vec3(0.93, 0.86, 0.80), col, 0.42) * (0.88 + 0.2 * vnoise(g * vec2(9.0, 2.0)));
			float d = vnoise(vec2(u * 11.0, v * 1.6 + 4.0)); c = mix(c, vec3(0.10, 0.05, 0.05), smoothstep(0.70, 0.76, d) * 0.85);
			float k = vnoise(vec2(u * 2.1, v * 1.0 + 9.0)); c = mix(c, vec3(0.13, 0.07, 0.06), smoothstep(0.80, 0.86, k));
			h = 1.0 - smoothstep(0.66, 0.76, d) * 0.6; rough = 0.3;
		} else if (bk_kind == 2) {                                          // T: pine, in scales
			vec2 q = g * vec2(1.7, 3.1) + vec2(0.55 * vnoise(vec2(v * 3.0, 1.0)), 0.35 * vnoise(vec2(u * 2.0, 5.0))), i = floor(q), f = q - i; float b1 = 9.0, b2 = 9.0, id = 0.0;
			for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 k = vec2(float(x), float(y)); float o = ihash(i + k + 7.0); float d = length((k + 0.5 + 0.40 * vec2(sin(o * 50.0), cos(o * 80.0)) - f) * vec2(1.0, 0.8)); if (d < b1) { b2 = b1; b1 = d; id = o; } else b2 = min(b2, d); }
			h = smoothstep(0.03, 0.20, b2 - b1); crack = 1.0 - h; c = mix(vec3(0.16, 0.075, 0.03), mix(col, vec3(0.95, 0.50, 0.22), 0.22) * (0.62 + 0.45 * id) * (0.85 + 0.3 * vnoise(g * vec2(16.0, 7.0))), h);
		} else if (bk_kind == 3) {                                          // S: smooth beech with eyes
			h = 0.7 + 0.3 * vnoise(g * vec2(3.0, 9.0)); c = mix(col, vec3(0.80, 0.90, 0.80), 0.20) * (0.55 + 0.45 * h);
			float ho = ihash(vec2(floor(u), 5.0 + seed)); vec2 q = (g - vec2(floor(u) + 0.3 + 0.4 * ho, 0.9 * (ho - 0.5))) * vec2(1.0, 0.55) * (1.0 + 0.7 * fract(ho * 7.0)); float d = length(q * vec2(1.0, 1.7)); c = mix(c, col * 0.25, smoothstep(0.035, 0.0, abs(d - 0.17)) * 0.9 + smoothstep(0.08, 0.05, d)); c *= 1.0 - 0.25 * smoothstep(0.05, 0.0, abs(d - 0.25));
			rough = 0.4;
		} else if (bk_kind == 4) {                                          // Z: oak, deep furrows that part and meet
			float w = v * 4.0 + 1.6 * (vnoise(vec2(u * 2.2, v * 1.2 + 2.0)) - 0.5) + 0.5 * sin(u * 5.0); float f = abs(fract(w) - 0.5) * 2.0;
			h = smoothstep(0.05, 0.55, f); crack = 1.0 - smoothstep(0.0, 0.30, f); c = mix(col * 0.18, col * 0.95, h) * (0.85 + 0.3 * vnoise(g * vec2(20.0, 6.0)));
		} else if (bk_kind == 5) {                                          // J: moss over it
			h = vnoise(g * vec2(6.0, 11.0)); crack = smoothstep(0.35, 0.2, h); c = vec3(0.24, 0.13, 0.07) * (0.6 + 0.7 * h);
			float m = smoothstep(0.42, 0.56, vnoise(g * 2.3 + 3.0) + 0.22 * n.y + 0.12); vec3 mo = col * (0.55 + 0.75 * vnoise(g * 26.0)); c = mix(c, mo, m); crack *= 1.0 - m; h = mix(h, 1.0, m);
		} else if (bk_kind == 6) {                                          // L: cherry, in bands that peel
			float f = fract(u * 4.0 + 0.12 * vnoise(vec2(u, v * 2.0))); h = smoothstep(0.0, 0.18, f); c = mix(col * 0.32, col * 0.92, h) * (0.9 + 0.25 * (1.0 - f)); c += 0.12 * col * smoothstep(0.12, 0.0, abs(f - 0.24)); crack = (1.0 - h) * 0.7;
		} else { h = vnoise(vec2(op.z * 9.0, v * 4.0)); c = bark * (0.6 + 0.6 * h); }
		if (!along) { c *= 0.75; }
		float lam = dot(n, normalize(vec3(-0.40, 0.75, 0.52)));
		c *= 0.36 + 0.86 * smoothstep(-0.45, 1.0, lam);
		c *= 1.0 - 0.28 * (1.0 - h) * rough;
		// a rope? no: the sawn edge, pale, where it ends
	}
	// firelight from the left and below, and what glows between them
	float fl = 0.85 + 0.15 * sin(clock * 11.0 + tq.x) * sin(clock * 7.3 + tq.y * 0.7);
	c += c * vec3(1.7, 0.70, 0.20) * max(dot(n, normalize(vec3(-0.75, -0.55, 0.35))), 0.0) * (0.35 + 0.30 * heat) * fl;
	float hot = clamp(crack * (0.10 + 0.40 * max(heat - 0.4, 0.0)), 0.0, 1.0);
	c += vec3(1.0, 0.24, 0.03) * hot * (0.6 + 0.5 * vnoise(tq * 3.0 + vec2(clock * 0.5, 0.0)) + 0.4 * beat) * 0.8;
	c *= 1.0 + 0.10 * piece;
	if (dying > 0.5) {
		float g = vnoise(tq * 6.0 + vec2(0.0, -clock * 1.2)) * 0.6 + vnoise(tq * 15.0) * 0.4;
		vec3 em = mix(vec3(0.95, 0.12, 0.01), vec3(1.0, 0.72, 0.22), smoothstep(0.35, 0.75, g)) * 1.25;
		c = mix(c, vec3(0.03, 0.02, 0.02), smoothstep(0.0, 0.5, cool) * 0.8);
		c = mix(c, em, smoothstep(0.25, 0.8, cool) * smoothstep(0.20, 0.45, g + 0.25 * min(cool, 1.0)));
		c = mix(c, vec3(0.30, 0.05, 0.02), smoothstep(1.2, 1.9, cool));
	}
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) {
		float g = fbm(tq * 3.0 + vec2(0.0, -clock * 2.4)) + 0.12;
		c = mix(c, mix(vec3(1.0, 0.18, 0.02), vec3(1.0, 0.76, 0.24), smoothstep(0.45, 0.85, g)) * (1.05 + 0.3 * sin(clock * 14.0)), ar * smoothstep(0.30, 0.52, g));
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = c, emi = vec3(0.0);
	block_end(alb, emi, op, on);
	ALBEDO = alb + emi;
}
