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
// Every piece is one snake: a head with a tongue, a patterned body through its blocks, a tail; it breathes, and wriggles as it falls. One
// that has lost all the others curls up. In a clear they make off, each to its side, in waves.
global uniform vec4 gust;     // x a thing has landed (1, going), yz where

vec2 side(int s) { return vec2(s == 8 ? 1.0 : (s == 4 ? -1.0 : 0.0), s == 1 ? 1.0 : (s == 2 ? -1.0 : 0.0)); }
// where on the snake p is: x how far from its middle line, y how thick it is there, z how far along (0..1 through this block), w the side
vec4 body(vec2 p, out vec2 dir) {
	int no = way_.x, k = way_.w;
	float t = clock * 1.3 + heat_t * 0.5, br = 1.0 + 0.035 * sin(clock * 1.9 + inst.a * 40.0);
	float wr = (bk_who == 1 ? 0.11 : 0.045 + 0.10 * gust.x) ;
	vec2 a = side(way_.y);
	if (k == 3) {                                            // a coil, seen from above, its head in the middle
		float r = length(p), an = atan(p.y, p.x) + inst.a * 6.0;
		float s = r * 5.0 - an / 6.2832;
		float i = floor(s + 0.5);
		float d = (s - i) / 5.0;
		dir = p / max(r, 0.001) * sign(d);
		float al = i + an / 6.2832;
		return vec4(abs(d), 0.108 * smoothstep(2.62, 2.30, al) * step(0.15, r) + (r < 0.15 ? 0.0 : 0.0), al * 1.3, sign(d));
	}
	if (k == 0) {                                            // through: straight, round a corner, or both ways
		int al = way_.z;
		bool v = (al & 3) != 0, h = (al & 12) != 0;
		int n = (al & 1) + ((al >> 1) & 1) + ((al >> 2) & 1) + ((al >> 3) & 1);
		if (n == 2 && v && h) {
			vec2 c = vec2((al & 8) != 0 ? 0.5 : -0.5, (al & 1) != 0 ? 0.5 : -0.5);
			vec2 q = p - c;
			float l = length(q);
			vec2 e1 = normalize(a * 0.5 - c);
			float th = acos(clamp(dot(q / max(l, 0.001), e1), -1.0, 1.0)) / 1.5708;
			float o = l - 0.5 - wr * sin(3.1416 * clamp(th, 0.0, 1.0)) * sin(t * 2.0 + float(no) * 2.0);
			dir = q / max(l, 0.001) * sign(o);
			return vec4(abs(o), 0.365 * br, th, sign(o));
		}
		if (n == 3) {
			vec2 b = abs(a.x) > 0.5 ? vec2(0.0, 1.0) : vec2(1.0, 0.0);
			float s = dot(p, b), x = dot(p, a);
			if (x > abs(s)) { dir = b * sign(s); return vec4(abs(s), 0.365 * br, 0.5 - x, sign(s)); }
			dir = a * sign(x);
			return vec4(abs(x), 0.365 * br, 0.5 + abs(s), sign(x));
		}
		float s = dot(p, a);
		vec2 b = vec2(-a.y, a.x);
		float o = dot(p, b) - wr * cos(3.1416 * s) * sin(t * 2.0 + float(no) * 2.0);
		dir = b * sign(o);
		return vec4(abs(o), 0.365 * br, 0.5 - s, sign(o));
	}
	vec2 b = vec2(-a.y, a.x);
	float s = dot(p, a), x = dot(p, b), R, o;
	if (k == 1) {                                            // the head looks away from the next
		float sw = 0.05 * sin(t * 1.4 + float(bk_kind)) * smoothstep(0.5, 0.0, s);
		o = x - sw;
		R = s > 0.02 ? mix(0.462, 0.262, smoothstep(0.02, 0.26, s)) + 0.103 * smoothstep(0.24, 0.5, s) : 0.462 * pow(max(1.0 - pow((0.02 - s) / 0.43, 2.4), 0.0), 0.62);
	} else if (k == 4) {                                     // a loop: it goes out and comes back
		o = x;
		R = s > 0.0 ? 0.385 : sqrt(max(0.385 * 0.385 - s * s, 0.0));
	} else {                                                 // the tail, curling
		float g = clamp(0.5 - s, 0.0, 1.0);
		o = x - 0.17 * sin(g * 5.2 + 0.4 * sin(t * 1.7)) * g;
		R = 0.365 * pow(clamp(1.0 - g / 0.93, 0.0, 1.0), 0.62);
	}
	dir = b * sign(o);
	return vec4(abs(o), R * br, 0.5 - s, sign(o));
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
	} else {                                                 // it flicks out now and then
		vec2 a = side(way_.y), b = vec2(-a.y, a.x);
		float f = fract(clock * 0.23 + float(bk_kind) * 0.37 + mid.x * 0.13);
		float out_ = way_.w == 1 && dying < 0.5 ? smoothstep(0.0, 0.02, f) * smoothstep(0.17, 0.14, f) * (0.75 + 0.25 * sin(f * 260.0)) : 0.0;
		if (bk_who == 2) out_ = 0.0;
		v = vec3(-a * (0.33 + (1.0 - UV.y) * 0.34 * out_) + b * (UV.x - 0.5) * 0.20 * step(0.01, out_), 0.12 + 0.05 * sin(f * 200.0) * (1.0 - UV.y) + 0.10);
	}
	op = v;
	if (dying > 0.5) {                                       // off to its side, in waves
		float k = max(bk2.y - 0.08 - 0.012 * (5.0 - abs(mid.x)), 0.0), sg = mid.x < 0.0 ? -1.0 : 1.0;
		float far = 26.0 * k * k + 3.0 * k;
		float x = mid.x + v.x + sg * far;
		if (part < 0.5) v *= 1.0 - smoothstep(0.0, 0.12, bk2.y);
		else {
			v.xy *= 1.0 - 0.45 * smoothstep(0.0, 0.5, k);
			v.x += sg * far;
			v.y += (0.62 * sin(x * 1.5 - sg * bk2.y * 22.0) + 0.9 * sin(mid.x * 7.0) * k) * smoothstep(0.0, 0.20, k);
			v.z += 1.6 * smoothstep(0.0, 0.18, k);
		}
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
	if (part > 1.5) {                                        // the tongue, forked
		float x = abs(tuv.x - 0.5) * 2.0, y = 1.0 - tuv.y;
		float mid_ = y < 0.55 ? 0.0 : (y - 0.55) * 1.7;
		if (abs(x - mid_) > 0.22) discard;
		c = vec3(0.62, 0.02, 0.06);
	} else if (part < 0.5) {                                 // a woven mat in its colour, dark
		vec2 q = (op.xy + bk_org.xy) * 6.0;
		vec2 i = floor(q), f = q - i - 0.5;
		bool over = mod(i.x + i.y, 2.0) > 0.5;
		float a = over ? f.x : f.y, b = over ? f.y : f.x;
		c = mix(vec3(0.20, 0.115, 0.05), col * 0.42, 0.55) * (0.45 + 0.65 * (1.0 - 3.0 * a * a) * (0.75 + 0.25 * (1.0 - 4.0 * b * b)));
		vec3 bq = block_in(op);
		c *= 1.0 - 0.6 * smoothstep(0.42, 0.48, max(abs(bq.x), abs(bq.y)));
		vec2 dir; vec4 bd = body(op.xy, dir);
		c *= 0.35 + 0.65 * smoothstep(0.0, 0.16, bd.x - bd.y + 0.05 * dir.y);
		if (way_.w == 3 && dying < 0.5) c *= 0.8;
	} else {
		vec2 dir;
		vec4 b = body(op.xy, dir);
		float head_r = way_.w == 3 ? length((op.xy - vec2(0.0, 0.0)) * vec2(1.0, 0.85)) : 9.0;
		if (b.x > b.y && head_r > 0.19) discard;
		float q = clamp(b.x / max(b.y, 0.001), 0.0, 1.0);
		vec3 n = vec3(dir * q, sqrt(max(1.0 - q * q, 0.0)));
		float u = float(way_.x) + b.z, v = asin(q) / 1.5708;                       // along it, and how far round its back
		if (way_.w == 3) u = b.z * 0.6;
		if (bk_kind == 2 && way_.x == 3) u -= 1.0;
		vec3 dark = col * col * 0.42 + col * 0.06, pale = mix(col, vec3(1.0, 0.93, 0.74), 0.66);
		c = col;
		float f = u * 2.0, e = px * 2.0;
		if (bk_kind == 0) { float w = tri(f); c = mix(c, pale, smoothstep(0.62 - e, 0.62 + e, w)); c = mix(c, dark * 0.5, smoothstep(0.07 + e, 0.07 - e * 0.2, abs(w - 0.62))); }                       // rings
		else if (bk_kind == 1) { float w = v + tri(f) * 0.95; c = mix(c, dark, smoothstep(0.62 + e, 0.62 - e, w)); c = mix(c, pale, smoothstep(0.30 + e, 0.30 - e, w)); c = mix(c, pale, smoothstep(0.05 + e, 0.05, abs(w - 1.35)) * 0.8); }     // diamonds
		else if (bk_kind == 2) { float w = 0.62 * sin(f * 4.7124) + 0.5 * vnoise(vec2(u * 7.0, v * 3.0)) - v * 0.9 + 0.12; c = mix(c, vec3(0.30, 0.115, 0.02), smoothstep(-e, e, w)); c = mix(c, vec3(0.62, 0.31, 0.05), smoothstep(0.28, 0.42, w)); }       // a python's saddles
		else if (bk_kind == 3) { c = mix(c, pale, smoothstep(0.10 + e, 0.10 - e, abs(v - 0.36))); c = mix(c, dark, smoothstep(0.14 + e, 0.14, v)); c = mix(c, dark, smoothstep(0.05 + e, 0.05, abs(v - 0.62))); }                  // stripes along it
		else if (bk_kind == 4) { float w = v * b.w + 0.42 * (tri(f * 1.25) * 2.0 - 1.0); c = mix(c, pale, smoothstep(0.17 + e, 0.17 - e, abs(w))); c = mix(c, dark * 0.6, smoothstep(0.05 + e, 0.05, abs(abs(w) - 0.23))); }        // a zigzag
		else if (bk_kind == 5) { vec2 g = vec2(fract(f * 1.5) - 0.5, (v - 0.42) * 1.5); float w = length(g); c = mix(c, dark, smoothstep(0.33 + e, 0.33 - e, w)); c = mix(c, pale, smoothstep(0.17 + e, 0.17 - e, w)); }            // eyes in two rows
		else { float w = step(0.5, fract(f * 1.5)) * 2.0 - 1.0; float g = step(0.34, v) * 2.0 - 1.0; c = mix(c, w * g > 0.0 ? dark : pale, 0.82); c = mix(c, col, smoothstep(0.70 - e, 0.72, v)); }                                 // a chequer
		// scales, each a little roof over the next
		if (px < 0.10) {
			vec2 s = vec2(u * 11.0, v * 5.0);
			s.y += 0.5 * mod(floor(s.x), 2.0);
			vec2 sf = fract(s) - vec2(0.5);
			float sc = length(sf * vec2(0.9, 1.0) + vec2(0.28, 0.0));
			float k = 1.0 - smoothstep(0.05, 0.10, px);
			c *= 1.0 + k * (0.20 * smoothstep(0.55, 0.25, sc) - 0.30 * smoothstep(0.52, 0.72, sc));
		}
		c = mix(c, vec3(0.95, 0.84, 0.62) * (0.6 + 0.4 * col), smoothstep(0.80, 0.95, v) * 0.55);           // the belly shows at its sides
		bool hd = way_.w == 1 || head_r < 0.19;
		vec2 h; float sz = 1.0;
		if (way_.w == 1) { vec2 a = side(way_.y); h = vec2(dot(op.xy, vec2(-a.y, a.x)), -dot(op.xy, a)); }
		else { h = op.xy * 2.3; sz = 2.3; }
		if (head_r < 0.19) { n = normalize(vec3(op.xy * 4.4, 0.75)); c = col; }
		if (hd) {                                            // plain on top, a mark between the eyes
			c = mix(c, mix(col, pale, 0.15), smoothstep(-0.30, -0.02, h.y));
			c = mix(c, dark, smoothstep(0.045 + px, 0.045, abs(abs(h.x) - 0.10 - 0.42 * max(0.10 - h.y, 0.0))) * smoothstep(0.16, 0.06, h.y) * smoothstep(-0.36, -0.16, h.y) * 0.8);
			c = mix(c, dark * 0.3, smoothstep(0.022 + px * 0.5, 0.012, length(vec2(abs(h.x) - 0.075, h.y - 0.355))));      // nostrils
		}
		float lam = dot(n, normalize(vec3(-0.42, 0.70, 0.58)));
		c *= 0.34 + 0.86 * smoothstep(-0.55, 0.95, lam);
		c += (vec3(1.0, 0.86, 0.62) * 0.30 + col * 0.25) * pow(max(dot(n, normalize(vec3(-0.30, 0.52, 0.80))), 0.0), 26.0);
		c += col * vec3(1.0, 0.7, 0.5) * 0.30 * pow(1.0 - n.z, 2.5) * smoothstep(0.2, -0.6, n.y);            // light thrown back from below
		if (way_.w == 3 && head_r >= 0.19) c *= 0.60 + 0.40 * smoothstep(0.19, 0.27, head_r);
		if (hd) {                                            // the eyes: they look where the piece is, and blink
			vec2 e_ = vec2(abs(h.x) - 0.205, h.y - 0.115);
			float r = length(e_), shut = max(step(0.985, sin(clock * 0.8 + inst.a * 90.0 + midx)), step(0.55, gust.x) * step(0.5, 1.0 - float(bk_who == 1)));
			shut = max(shut, dying);
			vec3 ey = mix(vec3(1.0, 0.86, 0.20), vec3(1.0, 0.98, 0.80), smoothstep(-0.08, 0.08, e_.y)) * 1.05;
			ey = mix(ey, vec3(0.02), smoothstep(px * 0.6, -px * 0.6, abs(e_.x + 0.008) - 0.026 * (1.0 - r * 6.0) - 0.006 - 0.02 * heat * 0.3));
			ey = mix(ey, vec3(1.0), smoothstep(0.025, 0.012, length(e_ - vec2(-0.03, 0.035))));
			ey = mix(ey, c * 0.55, shut);
			c = mix(c, c * 0.25, smoothstep(0.125 + px * 0.5, 0.115, r));
			c = mix(c, ey, smoothstep(0.100 + px * 0.5, 0.100 - px * 0.5, r));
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
