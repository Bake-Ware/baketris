shader_type spatial;
render_mode cull_back, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a its place in its piece
varying flat float turn;
varying flat ivec4 way_;      // its number, the side the one before is on, all it goes on to, what it is: 0 body 1 head 2 tail 3 curled up alone 4 a loop's end
varying flat float midx;
varying vec3 op;
varying float part;           // 0 the mat below, 1 the snake, 2 its tongue
varying vec2 tuv;
// Every piece is one fat earthworm in its burrow: rings, a saddle, a small face at one end. Thick and thin run along it as it breathes and
// stretches. Each of the seven is somebody: bands, freckles, spectacles, one eye... When a row goes they dive, each down a hole of its own.
global uniform vec4 gust;     // x a thing has landed (1, going), yz where

vec2 side(int s) { return vec2(s == 8 ? 1.0 : (s == 4 ? -1.0 : 0.0), s == 1 ? 1.0 : (s == 2 ? -1.0 : 0.0)); }
// where on the snake p is: x how far from its middle line, y how thick it is there, z how far along (0..1 through this block), w the side
float squeeze(float u) {                                       // thick and thin, running along it
	return 1.0 + 0.075 * sin(u * 4.4 - clock * (bk_who == 1 ? 7.0 : 2.1) - heat_t * 0.7 + inst.a * 30.0) + 0.05 * beat * heat * 0.33;
}
vec4 body(vec2 p, out vec2 dir) {
	int no = way_.x, k = way_.w;
	float t = clock * 1.1 + heat_t * 0.5, w = 0.055 + 0.09 * gust.x + (bk_who == 1 ? 0.05 : 0.0);
	vec2 a = side(way_.y);
	const float B = 0.405;
	if (k == 3) {                                            // curled up in a ring
		float r = length(p), an = atan(p.y, p.x);
		float al = (an + 3.1416) / 6.2832, d = r - 0.235 - 0.02 * sin(an * 3.0 + t);
		dir = p / max(r, 0.001) * sign(d);
		float g = clamp(1.0 - pow(abs(al * 2.0 - 1.0) / 0.93, 8.0), 0.0, 1.0);
		return vec4(abs(d), 0.185 * sqrt(g), al * 2.4, sign(d));
	}
	if (k == 0) {
		int al = way_.z;
		bool v = (al & 3) != 0, h = (al & 12) != 0;
		int n = (al & 1) + ((al >> 1) & 1) + ((al >> 2) & 1) + ((al >> 3) & 1);
		if (n == 2 && v && h) {
			vec2 c = vec2((al & 8) != 0 ? 0.5 : -0.5, (al & 1) != 0 ? 0.5 : -0.5);
			vec2 q = p - c;
			float l = length(q);
			vec2 e1 = normalize(a * 0.5 - c);
			float th = acos(clamp(dot(q / max(l, 0.001), e1), -1.0, 1.0)) / 1.5708;
			float o = l - 0.5 - w * sin(3.1416 * clamp(th, 0.0, 1.0)) * sin(t * 1.7 + float(no) * 2.0);
			dir = q / max(l, 0.001) * sign(o);
			return vec4(abs(o), B * squeeze(float(no) + th), th, sign(o));
		}
		if (n == 3) {
			vec2 b = abs(a.x) > 0.5 ? vec2(0.0, 1.0) : vec2(1.0, 0.0);
			float s = dot(p, b), x = dot(p, a);
			if (x > abs(s)) { dir = b * sign(s); return vec4(abs(s), B, 0.5 - x, sign(s)); }
			dir = a * sign(x);
			return vec4(abs(x), B * squeeze(float(no) + 0.5 + abs(s)), 0.5 + abs(s), sign(x));
		}
		float s = dot(p, a);
		vec2 b = vec2(-a.y, a.x);
		float o = dot(p, b) - w * cos(3.1416 * s) * sin(t * 1.7 + float(no) * 2.0);
		dir = b * sign(o);
		return vec4(abs(o), B * squeeze(float(no) + 0.5 - s), 0.5 - s, sign(o));
	}
	vec2 b = vec2(-a.y, a.x);
	float s = dot(p, a), x = dot(p, b), R, o;
	if (k == 1) {                                            // the face end: it nods
		o = x - 0.05 * sin(t * 1.3 + float(bk_kind)) * smoothstep(0.5, -0.2, s);
		float g = 0.02 + 0.03 * sin(t * 2.0 + float(bk_kind) * 2.0);
		R = s > g ? mix(0.435, B, smoothstep(g, 0.5, s)) : 0.435 * sqrt(max(1.0 - pow((g - s) / 0.46, 2.0), 0.0));
	} else if (k == 4) { o = x; R = s > 0.0 ? B : sqrt(max(B * B - s * s, 0.0)); }
	else {                                                   // the other end, blunt, curling
		float g = clamp(0.5 - s, 0.0, 1.0);
		o = x - 0.12 * sin(g * 4.0 + 0.5 * sin(t * 1.5)) * g;
		R = B * mix(1.0, 0.74, g) * sqrt(max(1.0 - pow(max(g - 0.42, 0.0) / 0.52, 2.4), 0.0));
	}
	dir = b * sign(o);
	return vec4(abs(o), R * squeeze(float(no) + 0.5 - s), 0.5 - s, sign(o));
}
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	ivec3 plc = block_place(inst.a);
	vec3 mid = MODEL_MATRIX[3].xyz;
	midx = mid.x;
	int own = int(bk.y + 0.5) & 15;
	int n = (own & 1) + ((own >> 1) & 1) + ((own >> 2) & 1) + ((own >> 3) & 1);
	bool pre = (own & plc.y) != 0;
	int one = pre ? plc.y : own;                             // (the one side there is, when the one before has gone)
	way_ = ivec4(plc.x, plc.y, own, 0);
	if (n == 0) way_.w = 3;
	else if (plc.x == 0 && pre) way_ = ivec4(0, plc.y, plc.y, 1);
	else if (n == 1 || (plc.x == 3 && pre)) way_ = ivec4(plc.x, one, one, bk_kind == 2 && plc.x == 2 ? 4 : 2);
	else if (!pre) way_.y = (own & 1) != 0 ? 1 : ((own & 2) != 0 ? 2 : 4);
	part = UV2.x;
	tuv = UV;
	vec3 v = VERTEX;
	if (part < 0.5) {
		if (abs(v.x) > 0.4 && bk_has(bk.y, v.x > 0.0 ? 8 : 4)) v.x = sign(v.x) * 0.5;
		if (abs(v.y) > 0.4 && bk_has(bk.y, v.y > 0.0 ? 1 : 2)) v.y = sign(v.y) * 0.5;
	} else if (part < 1.5) {
		vec2 dir;
		vec4 b = body(v.xy, dir);
		v.z = b.x < b.y ? sqrt(max(b.y * b.y - b.x * b.x, 0.0)) * 0.92 : -0.06;
	}
	op = v;
	if (dying > 0.5) {                                       // it starts, and is down its hole
		float k = max(bk2.y - 0.02 * abs(mid.x) * 0.6, 0.0);
		if (part > 0.5) {
			float up = smoothstep(0.0, 0.16, k), in_ = smoothstep(0.20, 0.62, k);
			float a = in_ * in_ * 7.0 * (fract(mid.x * 0.5) > 0.5 ? 1.0 : -1.0), s = (1.0 + 0.20 * up) * (1.0 - in_);
			vec2 q = v.xy * s;
			v.xy = vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a));
			v.z = v.z * s + 0.7 * sin(3.1416 * clamp(k / 0.30, 0.0, 1.0)) - 0.10 * in_;
		} else v *= 1.0 - smoothstep(0.80, 1.0, k);
	}
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = vec3(0.0, 0.0, 1.0);
	bk_light.a = 0.0;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, vec3(0.0, 0.3, 0.95), step(0.9, piece));
}
float tri(float x) { return abs(fract(x) - 0.5) * 2.0; }
void fragment() {
	vec3 col = inst.rgb, c;
	float px = fwidth(op.x) + fwidth(op.y);
	if (part < 0.5) {                                        // the burrow: dark crumbs, stones, its wall lit above
		vec2 q = op.xy + bk_org.xy;
		float n = vnoise(q * 7.0) * 0.6 + vnoise(q * 17.0) * 0.4;
		c = mix(vec3(0.052, 0.026, 0.014), vec3(0.18, 0.095, 0.050), n) * 0.9 + col * 0.10;
		vec2 g = q * 3.0, gi = floor(g); float h = ihash(gi);
		float st = length((g - gi - 0.5 - 0.25 * vec2(sin(h * 40.0), cos(h * 70.0))) * vec2(1.0, 1.4)) - 0.10 - 0.10 * h;
		c = mix(c, vec3(0.34, 0.27, 0.20) * (0.6 + 0.5 * h), smoothstep(0.03 + px, 0.0, st) * step(h, 0.35));
		vec3 bq = block_in(op);
		c *= 1.0 - 0.65 * smoothstep(0.41, 0.49, max(abs(bq.x), abs(bq.y)));
		vec2 dir; vec4 bd = body(op.xy, dir);
		c *= 0.35 + 0.65 * smoothstep(0.0, 0.14, bd.x - bd.y + 0.05 * dir.y);
		if (dying > 0.5) {
			float k = bk2.y, r = length(op.xy + 0.03 * vec2(vnoise(op.yx * 9.0)));
			float R = 0.46 * smoothstep(0.02, 0.18, k) * (1.0 - smoothstep(0.62, 0.86, k));
			c = mix(c, vec3(0.012, 0.006, 0.004), smoothstep(R + 0.02, R - 0.04, r));
			c += vec3(0.30, 0.18, 0.09) * smoothstep(0.07, 0.0, abs(r - R - 0.02)) * step(0.05, R) * smoothstep(-0.5, 0.5, op.y);
		}
	} else {
		vec2 dir;
		vec4 b = body(op.xy, dir);
		if (b.x > b.y) discard;
		float q = clamp(b.x / max(b.y, 0.001), 0.0, 1.0);
		float u = float(way_.x) + b.z, v = asin(q) / 1.5708;
		if (way_.w == 3) u = b.z;
		if (bk_kind == 2 && way_.x == 3) u -= 1.0;
		float rg = fract(u * 6.5), bump = sin(rg * 3.1416);                                // rings
		vec3 n = normalize(vec3(dir * q, sqrt(max(1.0 - q * q, 0.0))) + vec3(0.0));
		vec3 skin = mix(col, vec3(1.0, 0.72, 0.66), 0.22), pale = mix(col, vec3(1.0, 0.88, 0.78), 0.62), dark = col * col * 0.62 + col * 0.10;
		c = skin;
		float e = px * 2.0;
		bool face = way_.w == 1;
		if (bk_kind == 0) c = mix(c, pale, step(0.5, fract(floor(u * 6.5) / 3.0 + 0.1)) * 0.9);                           // I: every third ring is pale
		else if (bk_kind == 1) c = mix(c, dark, smoothstep(0.20 + e, 0.20 - e, length(vec2(fract(u * 2.0) - 0.5, (v - 0.30) * 1.1))));      // O: big spots
		else if (bk_kind == 2) c = mix(c, dark, smoothstep(0.12 + e, 0.12, abs(v - 0.22)) * 0.9);                       // T: two lines down its back
		else if (bk_kind == 3) { vec2 g = vec2(u * 7.0, v * 4.0); c = mix(c, pale, smoothstep(0.24 + e * 3.0, 0.24, length(fract(g) - 0.5)) * step(0.45, ihash(floor(g)))); }       // S: freckles
		else if (bk_kind == 4) c = mix(c, pale, smoothstep(0.14 + e, 0.14, v));                                             // Z: a pale stripe
		else if (bk_kind == 5) c = mix(c, dark, step(0.5, fract(floor(u * 6.5) * 0.5)) * 0.75);                              // J: ring by ring
		else c = mix(c, pale, smoothstep(0.30, 0.95, v) * 0.8);                                                            // L: a pale belly
		float sad = smoothstep(0.06, 0.02, abs(abs(u - 1.45) - 0.20) - 0.05) * 0.0 + smoothstep(0.30, 0.27, abs(u - 1.42));
		c = mix(c, mix(col * 1.05, vec3(1.0, 0.60, 0.42), 0.50), sad * 0.85);                                              // the saddle
		float lam = dot(n, normalize(vec3(-0.40, 0.72, 0.56)));
		c *= 0.40 + 0.78 * smoothstep(-0.6, 0.95, lam);
		float rings = face ? smoothstep(-0.05, 0.30, dot(op.xy, side(way_.y))) : 1.0;
		c *= 1.0 - (0.34 * (1.0 - bump) * (1.0 - sad * 0.8)) * rings;
		c += col * vec3(1.0, 0.55, 0.45) * 0.40 * pow(1.0 - n.z, 2.0) * smoothstep(0.3, -0.7, n.y);                         // light through its skin
		c += vec3(1.0, 0.94, 0.88) * smoothstep(0.90, 0.955, dot(n, normalize(vec3(-0.34, 0.56, 0.76)))) * (0.30 + 0.35 * bump * rings + 0.25 * (1.0 - rings));       // wet
		vec2 h = vec2(9.0);
		if (face) { vec2 a = side(way_.y); h = vec2(dot(op.xy, vec2(-a.y, a.x)), -dot(op.xy, a)); }
		if (way_.w == 3) h = (op.xy - vec2(-0.13, -0.20)) * 1.9;
		if (h.y < 5.0 && (face || length(h) < 0.45)) {                                   // a face: which way up it is, always up on the screen
			vec2 f = face ? op.xy + side(way_.y) * 0.08 : (op.xy - vec2(-0.17, -0.12)) * 1.9;
			float sc = clamp(bk2.y * 8.0, 0.0, 1.0) * dying;                                // (startled)
			float bl = step(0.985, sin(clock * 0.9 + inst.a * 70.0 + midx * 3.0)) * (1.0 - sc);
			vec2 look = vec2(piece_at.x - midx, piece_at.y - 6.0) * 0.004; look = clamp(look, vec2(-0.02), vec2(0.02));
			bool one = bk_kind == 6;
			vec2 ey = vec2(one ? f.x : abs(f.x) - 0.125, f.y - 0.07);
			float R = (one ? 0.135 : 0.098) * (1.0 + 0.25 * sc);
			float r = length(ey);
			vec3 w = vec3(0.98, 0.97, 0.92);
			vec2 pu = vec2(one ? f.x : f.x - 0.125 * sign(f.x), f.y - 0.07) - look;
			w = mix(w, vec3(0.03, 0.015, 0.02), smoothstep(px * 0.6, -px * 0.6, length(pu) - R * (0.52 - 0.25 * sc)));
			w = mix(w, vec3(1.0), smoothstep(px * 0.6, -px * 0.6, length(pu - vec2(-0.018, 0.022)) - R * 0.17));
			float lid = max(bl, bk_kind == 5 ? step(0.018, ey.y) : 0.0);                       // J: half asleep
			w = mix(w, skin * 0.72, lid);
			c = mix(c, dark * 0.35, smoothstep(R + 0.020 + px * 0.5, R + 0.012, r));
			c = mix(c, w, smoothstep(px * 0.5, -px * 0.5, r - R));
			if (bk_kind == 1) {                                                            // O: spectacles
				c = mix(c, vec3(0.05, 0.04, 0.05), smoothstep(px * 0.5, -px * 0.5, abs(r - R - 0.022) - 0.013));
				c = mix(c, vec3(0.05, 0.04, 0.05), smoothstep(px * 0.5, -px * 0.5, max(abs(f.y - 0.08) - 0.010, abs(f.x) - 0.03)));
			}
			vec2 m = f - vec2(0.0, -0.13);
			float mo = sc > 0.5 ? length(m * vec2(1.0, 0.8)) - 0.050 : max(abs(m.y - (bk_kind == 5 ? 0.0 : 2.6) * m.x * m.x) - 0.011, abs(m.x) - 0.085);
			c = mix(c, vec3(0.20, 0.02, 0.03), smoothstep(px * 0.6, -px * 0.4, mo));
			if (bk_kind == 0 || bk_kind == 4) c = mix(c, vec3(1.0, 0.36, 0.36), 0.45 * smoothstep(0.055, 0.02, length(vec2(abs(f.x) - 0.20, f.y + 0.06))));      // rosy cheeks
			if (bk_kind == 3) c = mix(c, vec3(0.05, 0.04, 0.04), smoothstep(px * 0.5, -px * 0.5, max(abs(f.y - 0.205 - 0.35 * abs(f.x)) - 0.014, abs(abs(f.x) - 0.12) - 0.05)));       // S: brows
		}
		c *= 1.0 + 0.04 * heat * beat;
	}
	c *= 1.0 + 0.10 * piece;
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) {
		float f = fbm((op.xy + bk_org.xy) * 2.6 + vec2(0.0, -clock * 3.0));
		c = mix(c, mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.72, 0.2), f) * (0.5 + 1.1 * f) * (1.0 + 0.3 * sin(clock * 14.0)), ar * 0.72);
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = c, emi = vec3(0.0);
	block_end(alb, emi, vec3(op.xy, 0.5), vec3(0.0, 0.0, 1.0));
	ALBEDO = alb + emi;
}
