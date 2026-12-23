shader_type spatial;
render_mode cull_back, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a its place in its piece
varying flat float turn;
varying flat ivec3 plc;
varying vec3 op;
varying vec3 on;
varying vec3 wn;
varying float fizz;           // 1: this corner is a bubble by now
// A capsule: a glossy cap of the piece's colour, pushed over a second half that is another stuff with each of the seven. The light goes
// through it and gathers on the far side; a window and a lamp are mirrored in it. A clear drops it in water: it froths away in bubbles.
global uniform vec4 gust;     // x a thing has landed (1, going), yz where

void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	plc = block_place(inst.a);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	fizz = 0.0;
	vec3 mid = MODEL_MATRIX[3].xyz;
	vec3 v = block_weld(VERTEX, op);
	bool second = plc.x >= 2 && bk_kind != 1;
	if (dying < 0.5) {
		if (second) v -= bn * 0.028 * smoothstep(0.02, 0.12, abs(dot(op.xy, vec2(plc.y == 8 ? 1.0 : (plc.y == 4 ? -1.0 : 0.0), plc.y == 1 ? 1.0 : (plc.y == 2 ? -1.0 : 0.0))) - 0.5));
		if (bk_kind == 1) v.z *= 0.86;                                                       // a tablet is flatter
	} else {
		float k = bk2.y;
		float r1 = bk_h(CUSTOM0.w + inst.a * 7.0 + 0.13), r2 = bk_h(CUSTOM0.w * 1.7 + inst.a * 3.0 + 0.71), r3 = bk_h(CUSTOM0.w * 2.3 + inst.a * 5.0 + 0.37);
		float go = 0.04 + 0.46 * r1;                                                         // when this bit of it comes loose
		float f = clamp((k - go) / 0.5, 0.0, 1.0);
		vec3 c = CUSTOM0.xyz, d = normalize(v - c + 0.0001);
		float t = max(k - go, 0.0);
		fizz = smoothstep(0.0, 0.12, f);
		float r = mix(0.235, 0.075 + 0.15 * r2 * r2, fizz) * (1.0 + 0.7 * f) * step(f, 0.80 + 0.19 * r3);      // (and it bursts)
		vec3 shake = vec3(sin(k * 130.0 + r1 * 50.0), cos(k * 117.0 + r2 * 50.0), 0.0) * 0.035 * (1.0 - fizz) * smoothstep(0.0, 0.05, k);
		v = c + d * r + shake + vec3((r2 - 0.5) * 2.6 * t + 0.20 * sin(t * 18.0 + r1 * 30.0) * fizz, t * (2.0 + 9.0 * r3), fizz * 0.4 + 3.0 * t);
		bn = mix(bn, d, 0.35 + 0.65 * fizz);
	}
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	wn = normalize(mat3(MODEL_MATRIX) * bn);
	bk_light.a = CUSTOM1.x * dying * (1.0 - fizz);
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, wn, step(0.9, piece));
}

// little balls packed in the clear half: how near one's middle, and which
vec2 beads(vec2 p, float sz) {
	p /= sz;
	p.x += 0.5 * mod(floor(p.y), 2.0);
	vec2 i = floor(p);
	vec2 f = p - i - 0.5 - (vec2(ihash(i), ihash(i + 91.0)) - 0.5) * 0.35;
	return vec2(length(f), ihash(i + 17.0));
}
void fragment() {
	vec3 col = inst.rgb, n = normalize(wn);
	vec2 tq = op.xy + bk_org.xy;
	float px = fwidth(op.x) + fwidth(op.y);
	vec2 to = vec2(plc.y == 8 ? 1.0 : (plc.y == 4 ? -1.0 : 0.0), plc.y == 1 ? 1.0 : (plc.y == 2 ? -1.0 : 0.0));       // the one before it lies there
	float along = 0.5 - dot(op.xy, to);                                                      // how far from the cap's edge
	bool second = plc.x >= 2;
	vec3 v = vec3(0.0, 0.0, 1.0);
	float face = max(n.z, 0.0);
	vec3 base = col, inner = vec3(0.0);
	float clear_ = 0.0, seam = 0.0;
	vec3 pale = mix(col, vec3(1.0, 0.97, 0.90), 0.50);
	vec2 par = tq - n.xy * 0.22;                                                             // what lies inside, bent by its curve
	if (bk_kind == 1) {                                                                      // a big chalky tablet, scored across, half of it dipped
		vec2 q = block_in(op).xy;
		bool low = plc.x >= 2;
		vec2 e = to;
		base = pale;
		// the score runs between the first two and the last two
		int nb = plc.x < 2 ? 0 : 1;
		float dx = min(bk_has(bk.y, 8) ? 0.5 - op.x : (bk_has(bk.y, 4) ? 0.5 + op.x : 9.0), 9.0);
		bool right = bk_has(bk.y, 4);
		base = right ? col : pale;
		seam = smoothstep(0.075 + px, 0.045, dx);
		base *= 0.96 + 0.08 * vnoise(tq * 22.0);
		base = mix(base, base * 0.42, seam * 0.8);
		n = normalize(n + vec3((right ? 1.0 : -1.0) * -1.2 * smoothstep(0.12, 0.05, dx), 0.0, 0.0));
	} else if (second) {
		if (bk_kind == 0) {                                                                  // I: white, with two rings of its colour round it
			vec2 d = bk_has(bk.y, 1) || bk_has(bk.y, 2) ? vec2(0.0, 1.0) : (bk_has(bk.y, 4) || bk_has(bk.y, 8) ? vec2(1.0, 0.0) : to);
			float s = abs(abs(dot(op.xy, d)) - 0.20);
			base = mix(mix(vec3(0.97, 0.94, 0.90), col, 0.16), col, smoothstep(0.075 + px * 0.5, 0.075 - px * 0.5, s));
		}
		else if (bk_kind == 2 || bk_kind == 6) {                                             // T, L: clear, full of little balls
			clear_ = 1.0;
			float sz = bk_kind == 2 ? 0.205 : 0.27;
			vec2 a = beads(par + 3.0, sz), b = beads(par * 1.12 + 7.7, sz);
			vec3 w = mix(vec3(1.0, 0.96, 0.88), col, 0.10);
			vec3 cb = b.y > 0.5 ? col : w, ca = a.y > 0.45 ? mix(col, vec3(1.0), 0.05) : w;
			inner = col * 0.16;
			inner = mix(inner, cb * (0.62 - 0.9 * b.x * b.x), smoothstep(0.47, 0.42, b.x));
			inner = mix(inner, ca * (1.05 - 1.5 * a.x * a.x), smoothstep(0.47, 0.42, a.x));
			base = inner;
		} else if (bk_kind == 3) base = col * col * 0.55 + col * 0.06;                       // S: the same, dark
		else if (bk_kind == 4) {                                                             // Z: striped round
			float s = fract((tq.x + tq.y) * 1.65 + 0.2);
			base = mix(vec3(0.97, 0.95, 0.98), col, smoothstep(0.5 - px, 0.5 + px, abs(s - 0.5) * 2.0));
		} else {                                                                             // J: clear, half full of powder
			clear_ = 1.0;
			float lvl = 0.02 + 0.05 * sin(tq.x * 3.0) + 0.02 * vnoise(tq * 9.0);
			float in_ = smoothstep(lvl + 0.05, lvl - 0.05, block_in(op).y - n.y * 0.1 + 0.1);
			base = mix(mix(col, vec3(1.0), 0.45) * 0.75, vec3(0.98, 0.96, 0.84) * (0.85 + 0.25 * vnoise(tq * 26.0)), in_ * 0.85);
			base = mix(base, col, 0.25);
		}
		seam = smoothstep(0.10, 0.0, along);                                                 // the cap's shadow on it
	} else {
		// the first half; its rim, a ring pressed in it; a print that nobody can read
		if (plc.x == 1) seam = 0.55 * smoothstep(0.030 + px, 0.012, abs(0.5 - abs(op.x) - 0.10) + (abs(op.x) < 0.2 ? 1.0 : 0.0)) * 0.0;
		if (plc.x == 0 && bk_who != 2) {
			vec2 q = op.xy * 1.0;
			float bar = max(abs(q.x) - 0.115, abs(abs(q.y) - 0.055) - 0.016);
			float dot_ = length(q - vec2(0.17, 0.055)) - 0.022;
			base = mix(base, mix(col, vec3(1.0), 0.72), smoothstep(px * 0.7, 0.0, min(bar, dot_)) * 0.45 * step(0.5, on.z));
		}
	}
	float own = bk_kind == 1 ? 0.35 : 1.0;                                                   // how glassy it is
	// light from the upper left, through it, and gathered at the lower right
	float lam = clamp(dot(n, normalize(vec3(-0.42, 0.68, 0.60))), -1.0, 1.0);
	vec3 c = base * (0.40 + 0.62 * smoothstep(-0.55, 0.95, lam));
	float far_ = pow(clamp(dot(n, normalize(vec3(0.50, -0.62, 0.42))), 0.0, 1.0), 2.6);
	c += (base * 0.75 + col * 0.35) * far_ * 0.62 * own;
	c *= 1.0 - 0.72 * seam;
	if (second && along < 0.14 && bk_kind != 1) c += vec3(0.12) * smoothstep(0.02, 0.0, abs(along - 0.12)) * face;
	// mirrored: a window above, a lamp's long tube, the counter's bright edge below
	vec3 r = reflect(-v, n);
	// a long lamp stands to the left and goes on over the top: a line down one that stands, along one that lies
	float side_ = smoothstep(0.26, 0.04, abs(r.x + 0.56)) * smoothstep(-0.55, -0.30, r.y) * smoothstep(0.80, 0.55, r.y);
	float top_ = smoothstep(0.26, 0.04, abs(r.y - 0.58)) * smoothstep(-0.75, -0.55, r.x) * smoothstep(0.70, 0.35, r.x);
	float win = max(side_ * smoothstep(0.75, 0.45, r.y), top_) * step(0.0, r.z + 0.2) * 0.62;
	float tube = 0.0;
	float low_ = smoothstep(-0.50, -0.80, r.y) * smoothstep(-1.0, -0.86, r.y) * 0.22;
	float fres = pow(1.0 - face, 3.0);
	c += vec3(0.95, 1.0, 0.98) * (win * 0.92 * own + tube * own * 0.7 + low_ * own) * (1.0 - 0.3 * seam) + vec3(0.62, 0.95, 0.88) * fres * 0.24 * own;
	c += col * (0.04 * heat * (0.4 + 0.6 * beat) + 0.10 * piece);
	if (bk_kind != 1 && heat > 0.9) {                                                        // it begins to work: bubbles run up in it
		vec2 b = par * vec2(5.2, 4.0) + vec2(0.0, -(clock * 0.9 + heat_t * 0.5));
		vec2 i = floor(b);
		float h = ihash(i);
		float d = length(b - i - 0.5 - vec2(0.25 * sin(clock * 3.0 + h * 30.0), 0.0));
		float R = 0.12 + 0.14 * h;
		c += vec3(0.8, 1.0, 0.95) * step(h, 0.16 * (heat - 0.6)) * (smoothstep(0.07, 0.02, abs(d - R)) * 0.5) * face;
	}
	if (dying > 0.5) {
		float k = bk2.y;
		float froth = smoothstep(0.35, 0.75, vnoise(tq * 14.0 + vec2(0.0, -k * 20.0)) + k * 1.8);
		c = mix(c, vec3(0.93, 1.0, 0.98) * (0.85 + 0.3 * vnoise(tq * 30.0)), froth * (1.0 - fizz) * 0.85);
		float ri = pow(1.0 - face, 1.6);
		vec3 bub = mix(col * 0.50 + vec3(0.02, 0.07, 0.07), mix(col, vec3(0.90, 1.0, 0.98), 0.72), smoothstep(0.10, 0.75, ri));
		bub += vec3(0.95) * smoothstep(0.965, 0.98, dot(n, normalize(vec3(-0.42, 0.55, 0.72)))) + col * 0.5 * pow(max(dot(n, normalize(vec3(0.5, -0.55, 0.62))), 0.0), 8.0);
		c = mix(c, bub, fizz);
	}
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) {
		float f = fbm(tq * 3.0 + vec2(0.0, -clock * 3.0));
		c = mix(c, mix(vec3(1.0, 0.20, 0.02), vec3(1.0, 0.75, 0.25), step(0.5, f)) * (1.0 + 0.3 * sin(clock * 14.0)), ar * smoothstep(0.38, 0.56, f) * 0.9);
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = c, emi = vec3(0.0);
	block_end(alb, emi, op, on);
	ALBEDO = alb + emi;
}
