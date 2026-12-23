// What every theme's blocks have in common, whatever they are made of: which neighbours a block
// touches, how deep in the stack it lies, how hot it is; those that are one thing (a piece, or all that
// touch of a colour: Joins) are welded into one; the lights that go by (the falling piece, a blast); and how a cleared one goes.
//
// INSTANCE_CUSTOM, as BoardView writes it (numbers that survive the Compatibility renderer's half floats):
//   x: kind * 4 + how bright; y: neighbours (1 up, 2 down, 4 left, 8 right) + 16 * those it is welded to
//   + 256 cut off above + 512 below; z: how deep it lies, 0..7, + 8 * the sides it is just melting into
//   + how hot (or how far the melting is; or how hard a cut one is pulled), 0..0.99; w: corners filled (1 up-left, 2 up-right, 4 down-left, 8 down-right) + a seed, 0..0.98
#include "shown.gdshaderinc"
global uniform vec4 piece_at;      // the falling piece's middle, z how strong its light is
global uniform vec4 piece_col;
global uniform vec4 boom_at;       // a blast's light in the world, w how bright now
global uniform vec4 boom_col;
uniform vec3 pals[7];              // the seven colours, linear
uniform int bk_who = 0;            // 0 the stack, 1 the falling piece, 2 one shown small
uniform float raw_inst = 0.0;      // 1: the scenery's own use of a block: INSTANCE_CUSTOM is a colour and a seed
uniform vec3 join = vec3(0.0);     // half its size, half its flat face, where the face's panel begins (0: these do not weld)
uniform int way = 1;               // Joins: 0 colours melt together, 1 pieces are solid, 2 every block by itself
uniform vec4 fuse_col = vec4(1.0, 1.0, 1.0, 0.0);     // the light where two melt together; a 0: the piece's own colour
uniform float top_lip = 0.20;          // how much the open top of the stack catches the light
uniform float crev = 0.55;         // how dark it is between two that only touch
uniform vec4 sink = vec4(0.0, 0.0, 0.0, 0.34);        // what the buried ones fade to (linear), and how far
uniform vec4 hot_col = vec4(1.0, 0.34, 0.05, 1.0);    // what heat looks like here (linear), and how strong
uniform float lights = 1.0;        // how much of the lights that go by it takes
uniform float dying = 0.0;         // 1: these are cleared blocks, going (bk.w is how far)
uniform int die_how = 0;
uniform vec4 die_a = vec4(8.0, 5.0, 24.0, 6.0);       // thrown out, up, pulled down, turned
uniform vec4 die_b = vec4(1.0, 0.5, 0.45, 0.3);       // gone by growing small from (share of its time), of its own time a bit's start is put off, seconds it all takes, flash
uniform vec3 die_in = vec3(1.0);                      // what it is like inside
varying flat vec4 bk;              // neighbours, welded, how deep 0..1, how hot
varying flat vec4 bk2;             // corners, how far gone; the sides just melting; how far, or how hard a cut is pulled
varying flat vec4 bk_o;            // bk_org; w: bk_kind + 8 * bk_cut (each varying is a whole slot, and phones have few: tests/test_shaders.gd)
#define bk_org bk_o.xyz              // where this block is in the pattern of what it is made of: one that is welded goes on from the next
#define bk_kind (int(bk_o.w) & 7)
#define bk_cut float(int(bk_o.w) >> 3)      // 1 cut off above, 2 below
varying vec4 bk_light;             // rgb: the lights that go by; a: a cut face

vec4 block_inst(vec4 c, out vec4 b, out vec4 b2, out int kd, out float cu) {
	b2 = vec4(0.0);
	cu = 0.0;
	kd = 0;
	b = vec4(0.0);
	if (raw_inst > 0.5) return c;
	float k = floor(c.x / 4.0 + 0.0001);
	kd = clamp(int(k), 0, 6);
	float side = floor(c.z / 8.0 + 0.0001);
	b = vec4(mod(c.y, 16.0), mod(floor(c.y / 16.0), 16.0), floor(c.z - side * 8.0) / 7.0, fract(c.z) / 0.99);
	cu = floor(c.y / 256.0);
	if (dying < 0.5 && (side > 0.5 || (cu > 0.5 && way == 0))) {
		b2.zw = vec2(side, b.w);
		b.w = 0.0;
	}
	if (join.x <= 0.0) { b.y = 0.0; b2.z = 0.0; }
	b2.x = floor(c.w);
	if (dying > 0.5) {
		b2.y = b.w;                   // how far gone
		b.w = b.z;                    // and its depth is how hot it is
		b.z = 0.0;
	}
	return vec4(pals[kd] * (c.x - k * 4.0), fract(c.w) / 0.98);
}
// (a function may not write a varying)
#define BLOCK_INST(c) vec4 bk_a; vec4 bk_b; int bk_c; float bk_d; inst = block_inst(c, bk_a, bk_b, bk_c, bk_d); bk = bk_a; bk2 = bk_b; bk_o.w = float(bk_c) + 8.0 * bk_d; bk_o.xyz = join.x > 0.0 && bk_who < 2 ? MODEL_MATRIX[3].xyz - (bk_who == 1 ? vec3(piece_at.xy, 0.0) : vec3(0.0)) : vec3(inst.a * 57.0)
bool bk_has(float bits, int b) { return (int(bits + 0.5) & b) != 0; }

// the shape of its bevel, across a side it is welded on: flat, then the bevel
vec2 bk_prof(vec2 a) {
	float o = join.y;
	if (max(a.x, a.y) < o) return a;
	if (min(a.x, a.y) <= o + 0.002) return vec2(a.x >= a.y ? join.x : a.x, a.x >= a.y ? a.y : join.x);
	vec2 d = a - o;
	return vec2(o) + normalize(d + 0.0001) * (join.x - o) * 0.75;
}
// a welded side has no bevel and no gap: its corners are pulled out to where the next block begins. A side
// that is just melting into its neighbour gets there in a moment, with a wobble; a cut one ends in a flat
// face, sawn through; one of a body that is being pulled apart is drawn out into a neck.
vec3 block_join(vec3 v, inout vec3 n) {
	if (join.x <= 0.0) return v;
	int sx = v.x > 0.0 ? 8 : 4, sy = v.y > 0.0 ? 1 : 2;
	bool cy = bk_cut > 0.5 && bk_has(bk_cut, sy);
	if (bk.y < 0.5 && !cy) return v;
	vec3 a = abs(v), s = sign(v), nn = n, was = v;
	bool wx = bk_has(bk.y, sx), wy = bk_has(bk.y, sy) || cy;
	bool x = wx && a.x >= join.y - 0.002, y = wy && a.y >= join.y - 0.002;
	if (x && y) {
		a.z = a.z > join.y - 0.002 ? join.x : a.z;
		a.xy = vec2(0.5);
		if (abs(n.z) > 0.2) nn = vec3(0.0, 0.0, sign(n.z));
	} else if (x) {
		a.yz = bk_prof(a.yz);
		a.x = 0.5;
		if (length(n.yz) > 0.3) nn = normalize(vec3(0.0, n.yz));
	} else if (y) {
		a.xz = bk_prof(a.xz);
		a.y = 0.5;
		if (length(n.xz) > 0.3) nn = normalize(vec3(n.x, 0.0, n.z));
	}
	// the face's panel runs on through the weld
	if (!x && wx && a.x >= join.z - 0.002 && a.z > 0.2) a.x = 0.5;
	if (!y && wy && a.y >= join.z - 0.002 && a.z > 0.2) a.y = 0.5;
	vec3 to = s * a;
	if (cy) {
		if (way == 0) {                                    // a neck
			float k = bk2.w * smoothstep(0.0, 0.5, a.y);
			to.y += s.y * k * 0.42;
			to.xz *= 1.0 - 0.55 * k;
		} else to.y = s.y * min(abs(to.y), 0.488);         // (a saw's width)
	}
	if (bk2.z > 0.5) {
		bool mx = x && bk_has(bk2.z, sx), my = y && bk_has(bk2.z, sy);
		if (mx || my) {
			float k = bk2.w;
			float f = 1.0 - exp(-k * 5.0) * cos(k * 9.0);
			to = mix(was, to, vec3(f));
			nn = normalize(mix(n, nn, clamp(f, 0.0, 1.0)));
		}
	}
	n = nn;
	return to;
}
// what lies on a block's sides goes where the side goes: nothing of it between two that are one
vec3 block_top(vec3 v) {
	if (join.x <= 0.0 || bk.y < 0.5) return v;
	vec3 a = abs(v);
	if (a.z >= max(a.x, a.y)) return v;
	return bk_has(bk.y, a.x > a.y ? (v.x > 0.0 ? 8 : 4) : (v.y > 0.0 ? 1 : 2)) ? vec3(0.0) : v;
}
// a theme that moves its blocks' corners about leaves the welded ones where they meet
vec3 block_weld(vec3 v, vec3 op) {
	if (join.x <= 0.0 || bk.y < 0.5) return v;
	bool w = (op.x > 0.498 && bk_has(bk.y, 8)) || (op.x < -0.498 && bk_has(bk.y, 4)) || (op.y > 0.498 && bk_has(bk.y, 1)) || (op.y < -0.498 && bk_has(bk.y, 2));
	return w ? op : v;
}

mat3 bk_rot(vec3 ax, float a) {
	float s = sin(a), c = cos(a), o = 1.0 - c;
	return mat3(vec3(o * ax.x * ax.x + c, o * ax.x * ax.y + ax.z * s, o * ax.z * ax.x - ax.y * s),
		vec3(o * ax.x * ax.y - ax.z * s, o * ax.y * ax.y + c, o * ax.y * ax.z + ax.x * s),
		vec3(o * ax.z * ax.x + ax.y * s, o * ax.y * ax.z - ax.x * s, o * ax.z * ax.z + c));
}
float bk_h(float x) { return fract(sin(x * 91.7) * 4375.85); }

// how a cleared block goes. bit: the middle of the piece of it this corner is of, and its number.
//   0 breaks and falls; 1 squashed flat; 2 swells and pops; 3 hangs, then runs down; 4 a switched-off
//   tube: to a line, to a dot; 5 goes a bit at a time, where it is; 6 slides apart along the cut;
//   7 torn: its strips curl away; 8 burns away from below; 9 drifts off
vec3 block_die(vec3 v, inout vec3 n, vec4 bit, float sd, vec3 at) {
	if (dying < 0.5 || die_how >= 10) return v;      // (10: the theme's own way, in its own shader)
	float T = max(die_b.z, 0.05);
	float r1 = bk_h(bit.w + sd * 7.0 + 0.13), r2 = bk_h(bit.w * 1.7 + sd * 3.0 + 0.71), r3 = bk_h(bit.w * 2.3 + sd * 5.0 + 0.37);
	float k = clamp((bk2.y - r1 * die_b.y) / max(1.0 - die_b.y, 0.05), 0.0, 1.0);
	float t = k * T;
	vec3 c = bit.xyz;
	vec3 q = v - c;
	vec3 r = vec3(r1, r2, r3) - 0.5;
	float s = 1.0 - smoothstep(die_b.x, 1.0, k);
	vec3 go = vec3(0.0);
	float turn = 0.0;
	if (die_how == 0 || die_how == 9) {
		vec3 dir = normalize(c + r * 0.9 + vec3(0.0, 0.0, 0.35));
		go = dir * die_a.x * (0.5 + r2) * t + vec3(at.x * 0.10 * die_a.x * t, die_a.y * (0.4 + r3) * t - 0.5 * die_a.z * t * t, 0.0);
		if (die_how == 9) go += vec3(sin(t * 7.0 + r1 * 20.0), cos(t * 6.0 + r2 * 20.0), 0.0) * 0.35 * k;
		turn = die_a.w * t * (0.4 + r1);
	} else if (die_how == 1) {
		float f = smoothstep(0.0, 0.35, k) - 0.12 * sin(k * 18.0) * exp(-k * 7.0);
		v.y = mix(v.y, -0.5 + (v.y + 0.5) * 0.10, f);
		v.xz *= 1.0 + 0.55 * f;
		v.z += 0.7 * f;
		return v * vec3(s, mix(1.0, s, 0.5), s);
	} else if (die_how == 2) {
		float up = smoothstep(0.0, 0.30, k);
		float bang = smoothstep(0.30, 0.42, k);
		go = normalize(c + r * 0.4) * bang * (die_a.x * T * (0.4 + r2)) * k + vec3(0.0, -0.5 * die_a.z * t * t * bang, 1.2 * up);
		s *= mix(1.0 + 0.45 * up + 0.05 * sin(k * 60.0), 0.75, bang);
		turn = bang * die_a.w * t;
		c *= 1.0 + 0.45 * up;
	} else if (die_how == 3) {
		float f = k * k;
		float dr = f * (1.2 + 3.2 * bk_h(floor(v.x * 6.0 + at.x * 6.0) * 0.31 + sd));
		v.y -= dr * (0.55 - v.y);
		v.x *= mix(1.0, 0.35 + 0.3 * r1, f);
		v.z = v.z * mix(1.0, 0.4, f) + f * 0.6;
		return v * vec3(s, 1.0, s);
	} else if (die_how == 4) {
		float a = smoothstep(0.15, 0.45, k), b = smoothstep(0.5, 0.9, k);
		return vec3(v.x * mix(1.0 + 0.5 * a, 0.0, b), v.y * mix(1.0, 0.035, a) * (1.0 - b), v.z * (1.0 - a * 0.8) + 0.4 * a);
	} else if (die_how == 5) {
		s = 1.0 - step(0.02 + 0.6 * (0.55 * r1 + 0.45 * (0.5 - c.y)), bk2.y);
		go = vec3(0.0, -0.5 * die_a.z * t * t * step(0.001, die_a.z), 0.0);
	} else if (die_how == 6) {
		float side = bit.w > 0.5 ? 1.0 : -1.0;
		float f = 1.0 - pow(1.0 - k, 3.0);
		go = vec3(side * f * 0.55, side * f * 0.10 - 0.5 * die_a.z * t * t * smoothstep(0.25, 0.6, k), 0.5 + f * 1.1);
		turn = side * f * 0.55;
	} else if (die_how == 7) {
		float f = k * k;
		go = vec3((c.x * 3.0 + r.x) * die_a.x * 0.3 * t, die_a.y * t - 0.5 * die_a.z * t * t, 1.2 * f + r2 * f * 2.0);
		float curl = f * 2.6 * (v.y + 0.5);
		q = vec3(q.x, q.y * cos(curl), q.z + abs(q.y) * sin(curl) * 0.9);
		turn = die_a.w * t * (r1 - 0.2);
	} else {
		float line = -0.65 + 1.7 * bk2.y + (r1 - 0.5) * 0.4;      // a front that climbs
		float past = smoothstep(line + 0.05, line - 0.25, c.y);
		s = 1.0 - past;
		go = vec3((r2 - 0.5) * 0.5, past * 1.6, past * 0.5);
	}
	mat3 m = bk_rot(normalize(r + vec3(0.001, 0.002, 0.003)), turn);
	n = normalize(m * n);
	return c + go + m * (q * s);
}

// the lights that go by, worked out at the corners
vec3 block_lights(vec3 w, vec3 nw, float own) {
	vec3 l = vec3(0.0);
	if (raw_inst < 0.5) {
		vec3 d = vec3(piece_at.xy, 0.9) - w;
		float q = dot(d, d);
		l += piece_col.rgb * piece_at.z * (1.0 - own) * (0.25 + 0.75 * max(0.0, dot(nw, d) / sqrt(q + 0.01))) / (1.0 + q * 0.30);
	}
	if (boom_at.w > 0.001) {
		vec3 d = boom_at.xyz - w;
		float q = dot(d, d);
		l += boom_col.rgb * boom_at.w * (0.12 + 0.88 * max(0.0, dot(nw, d) / sqrt(q + 0.01))) / (1.0 + q * 0.012);
	}
	return l / (1.0 + 0.40 * max(l.r, max(l.g, l.b))) * lights;      // (however bright it is, the shape of what it falls on stays)
}

// 1 at a block's outer edges, 0 in the middle of its faces: a weld is not an edge
float block_edge(vec3 p) {
	vec3 a = abs(p) * 2.0;
	if (bk.y > 0.5) {
		bool x = bk_has(bk.y, p.x > 0.0 ? 8 : 4), y = bk_has(bk.y, p.y > 0.0 ? 1 : 2);
		if (x && y) {                          // the inside of a corner, where the piece turns
			bool full = bk_has(bk2.x, (p.y > 0.0 ? 1 : 4) * (p.x > 0.0 ? 2 : 1));
			a.xy = vec2(full ? 0.0 : min(a.x, a.y));
		} else if (x) a.x = 0.0;
		else if (y) a.y = 0.0;
	}
	float mx = max(a.x, max(a.y, a.z));
	float mn = min(a.x, min(a.y, a.z));
	return a.x + a.y + a.z - mx - mn;
}

// how a block sees the body it is part of. The same place, but 0 across every side it is welded on: what
// is drawn from this (a rim, a bevel, a shade) is drawn round the whole body, not round each block
vec3 block_in(vec3 p) {
	if (bk.y < 0.5) return p;
	bool x = bk_has(bk.y, p.x > 0.0 ? 8 : 4), y = bk_has(bk.y, p.y > 0.0 ? 1 : 2);
	if (x && y) {
		bool full = bk_has(bk2.x, (p.y > 0.0 ? 1 : 4) * (p.x > 0.0 ? 2 : 1));
		float q = full ? 0.0 : min(abs(p.x), abs(p.y));
		return vec3(sign(p.xy) * q, p.z);
	}
	return vec3(x ? 0.0 : p.x, y ? 0.0 : p.y, p.z);
}
// how near the skin of its body, 0 in the middle, 0.5 at the edge, on the face it is looked at on
float block_rim(vec3 p, vec3 n) {
	vec3 q = abs(block_in(p)) * (1.0 - step(0.6, abs(n)));
	return max(q.x, max(q.y, q.z));
}
// how far from the line that runs through the middles of a body's blocks
float block_spine(vec2 p) {
	float d = length(p);
	if (bk_has(bk.y, p.x > 0.0 ? 8 : 4)) d = min(d, abs(p.y));
	if (bk_has(bk.y, p.y > 0.0 ? 1 : 2)) d = min(d, abs(p.x));
	return d;
}
// its own number, where a pattern starts from: one of a body starts where the rest do
float block_own(float sd) { return bk.y > 0.5 ? 0.0 : sd; }
// Where in its piece a block is, out of its seed (inst.a): only in the themes from 65 on that join by PIECE. x its number from the head on,
// 0..3; y the side the one before it is on, as a neighbour's bit (1 up, 2 down, 4 left, 8 right), the head's: where the one after it is;
// z one of four, the piece's own. The one before may be gone (a clear): then bk.y has not got that bit. See Joins.path.
ivec3 block_place(float a) {
	int k = int(a * 64.0);
	return ivec3(k & 3, 1 << ((k >> 2) & 3), (k >> 4) & 3);
}
// one block of a body (nearly always just one): where a thing is drawn that a piece has one of
bool block_first() { return !bk_has(bk.y, 4) && !bk_has(bk.y, 2); }

// last of all, over the theme's own look
void block_end(inout vec3 alb, inout vec3 emi, vec3 p, vec3 n) {
	if (raw_inst > 0.5) { alb = shown(alb); emi = shown(emi); return; }
	vec3 all = alb + emi;
	vec2 a = smoothstep(vec2(0.33), vec2(0.5), abs(p.xy));
	bool ox = bk_has(bk.x, p.x > 0.0 ? 8 : 4), oy = bk_has(bk.x, p.y > 0.0 ? 1 : 2);
	bool wx = bk_has(bk.y, p.x > 0.0 ? 8 : 4), wy = bk_has(bk.y, p.y > 0.0 ? 1 : 2);
	float front = step(0.5, n.z);
	float dark = max(ox && !wx ? a.x * a.x : 0.0, oy && !wy ? a.y * a.y : 0.0) * crev * front;
	float m = 1.0 - dark;
	float d = bk.z * sink.a;
	alb *= m * (1.0 - d);
	emi *= m * (1.0 - d);
	emi += sink.rgb * d;
	if (!bk_has(bk.x, 1) && bk.x > 0.5) emi += all * top_lip * (n.y > 0.5 ? 1.6 : smoothstep(0.05, 0.5, p.y) * front);     // the open top, in the light
	emi += (all * 0.9 + 0.012) * bk_light.rgb;
	if (bk2.z > 0.5) {                         // where two are melting into one: a seam of light that closes
		float k = bk2.w;
		float q = max(bk_has(bk2.z, p.x > 0.0 ? 8 : 4) ? abs(p.x) : 0.0, bk_has(bk2.z, p.y > 0.0 ? 1 : 2) ? abs(p.y) : 0.0);
		vec3 c = mix(pals[bk_kind] * 1.6 + 0.35, fuse_col.rgb, fuse_col.a);
		emi += c * smoothstep(0.5 - 0.42 * (1.0 - k) - 0.03, 0.5, q) * (1.0 - k) * (1.0 - k) * 1.5;
	}
	bool cut_ = way == 1 && bk_cut > 0.5 && bk_has(bk_cut, p.y > 0.0 ? 1 : 2);
	if (cut_) {                                // what it is made of, where the saw went through
		float jag = 0.012 * sin(p.x * 61.0) + 0.010 * sin(p.x * 23.0);
		float raw = max(step(0.7, abs(n.y)), smoothstep(0.405 + jag, 0.425 + jag, abs(p.y)) * front);
		vec3 c = die_in * mix(vec3(1.0), pals[bk_kind], 0.55) * (0.80 + 0.25 * step(0.5, fract(p.x * 13.0 + p.z * 5.0)));
		alb = mix(alb, c * 0.75, raw * 0.85);
		emi = mix(emi, c * 0.22, raw * 0.85);
	}
	if (bk.w > 0.002) {                        // hot, and cooling
		float h = bk.w * hot_col.a;
		if (bk_cut > 0.5) h *= cut_ ? smoothstep(-0.2, 0.5, abs(p.y)) : 0.0;
		float r = smoothstep(0.30, 1.0, max(abs(p.x), abs(p.y)) * 2.0);      // hottest at its edges and in the cracks; what it is made of still shows
		float tone = 0.55 + 0.9 * clamp(dot(all, vec3(0.4)), 0.0, 1.0);
		emi = emi * (1.0 - 0.6 * h) + (hot_col.rgb * h * (0.42 + 0.70 * r) + mix(hot_col.rgb, vec3(1.0, 0.8, 0.4), 0.5) * h * h * h * 0.75 * r * r) * tone;
		alb *= 1.0 - 0.8 * h;
	}
	if (dying > 0.5) {
		float k = bk2.y;
		float in_ = step(0.5, bk_light.a);
		alb = mix(alb, die_in * mix(vec3(1.0), pals[bk_kind], 0.45), in_);
		emi = mix(emi, die_in * mix(vec3(1.0), pals[bk_kind], 0.45) * 0.25, in_);
		emi += (mix(hot_col.rgb, vec3(1.0), 0.35) * 0.9 + all) * die_b.w * exp(-k * 7.0) * step(0.0005, k);
		if (die_how == 8) emi += hot_col.rgb * 3.0 * smoothstep(0.30, 0.0, abs(p.y - (-0.65 + 1.7 * k)));
		if (die_how == 4) emi += pals[bk_kind] * 1.6 * smoothstep(0.1, 0.4, k);
	}
	if (dying > 0.5 || bk.w > 0.002) {         // white hot, but not so white that there is nothing to see in it
		float q = max(emi.r, max(emi.g, emi.b));
		emi *= q > 1.0 ? (1.0 + 0.55 * (1.0 - exp(1.0 - q))) / q : 1.0;
	}
	alb = shown(alb) * LIT;
	emi = shown(emi);
}
