shader_type spatial;
render_mode cull_back, fog_disabled;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
#include "relief.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a a seed
varying flat float turn;
varying vec4 op_;
#define op op_.xyz
#define crack op_.w      // a cleared one: how far gone, its own time
global uniform vec4 gust;     // x a thing has landed (1, going), yz where
// Seven sweets: 0 a stick of rock with its stripes wound round it, 1 blue glass with a ribbon pulled through it, 2 a humbug, 3 a gum rolled in
// sugar, 4 liquorice in layers, 5 gums cast as little bears, 6 jellied slices of orange. All of it gives: what lands goes through the
// heap as a shiver. Cleared, the boiled ones crack to splinters and the gums are pulled long and snap.
vec3 wobble(vec3 w, float loose) {
	vec2 d = w.xy - gust.yz;
	float r = length(d), k = gust.x * exp(-0.16 * r) * loose;
	float a = sin(clock * 34.0 - r * 1.5), b = cos(clock * 29.0 - r * 1.3);
	vec3 o = vec3(d / max(r, 0.6) * a * 0.085 * k, 0.0);
	o.y += b * 0.075 * k;
	o += vec3(sin(clock * 1.9 + heat_t * 0.8 + w.y * 1.7), cos(clock * 1.6 + heat_t * 0.7 + w.x * 1.5), 0.0) * (0.008 + 0.006 * heat) * loose;
	return o;
}
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	RELIEF_ON(bn);
	RELIEF_AXES;
	vec3 at = MODEL_MATRIX[3].xyz;
	turn = morph_glow(at);
	crack = 0.0;
	vec3 v = block_weld(VERTEX, op);
	if (dying > 0.5) {
		bool gum = bk_kind == 3 || bk_kind == 5 || bk_kind == 6;
		float r1 = bk_h(CUSTOM0.w + inst.a * 7.0 + 0.13), r2 = bk_h(CUSTOM0.w * 1.7 + inst.a * 3.0 + 0.71), r3 = bk_h(CUSTOM0.w * 2.3 + inst.a * 5.0 + 0.37);
		float k = max(bk2.y - 0.10 * bk_h(at.x * 0.7), 0.0) / 0.90;
		crack = k;
		vec3 c = CUSTOM0.xyz, q = v - c;
		if (gum) {                                                     // up on its toes, long and thin, and it lets go
			float pull = smoothstep(0.0, 0.42, k), snap = smoothstep(0.42, 0.52, k), t = max(k - 0.42, 0.0) * 1.1;
			float side = v.y > 0.0 ? 1.0 : -1.0;
			vec3 s = vec3(mix(1.0, 0.42 + 0.30 * abs(v.y) * 2.0, pull), 1.0 + 1.25 * pull, mix(1.0, 0.6, pull));
			vec3 p = v * s * (1.0 - 0.72 * snap);
			p.x += 0.10 * sin(k * 55.0 + v.y * 6.0) * pull * (1.0 - snap);
			p.y += side * snap * (0.55 + 5.5 * t) * (0.6 + 0.6 * bk_h(at.x)) - 11.0 * t * t;
			p.x += side * snap * (bk_h(at.x * 1.3) - 0.5) * 9.0 * t;
			p.z += 0.9 * pull + 3.0 * t;
			mat3 m = bk_rot(vec3(0.0, 0.0, 1.0), side * t * 9.0 * (bk_h(at.x * 2.1) - 0.5));
			v = m * p * vec3(1.0 - smoothstep(0.80, 1.0, k));
			v += vec3(0.0, 0.0, 0.0);
		} else {                                                       // cracks run through it, and it goes like a dropped plate
			float held = smoothstep(0.0, 0.10, k), t = max(k - 0.14 - 0.05 * r3, 0.0) * 0.95;
			mat3 m = bk_rot(normalize(vec3(r1, r2, r3) - 0.5 + 0.001), t * (9.0 + 16.0 * r1));
			vec3 dir = normalize(c + (vec3(r1, r2, r3) - 0.5) * 1.1 + vec3(0.0, 0.0, 0.35));
			v = c * (1.0 + 0.14 * held) + dir * t * (9.0 + 11.0 * r2) + vec3(at.x * 0.55 * t, 6.0 * t - 24.0 * t * t, 0.0) + m * (q * (1.0 - smoothstep(0.60, 1.0, k)));
			bn = normalize(m * bn);
		}
	} else if (bk_who < 2) {
		vec3 w = bk_who == 1 ? op + bk_org : at + op;
		float loose = bk_who == 1 ? 1.6 : smoothstep(5.0, 4.2, abs(w.x)) * smoothstep(0.0, 0.8, w.y);
		v += wobble(w, loose);
	}
	VERTEX = morph_shape(v, at);
	NORMAL = bn;
	bk_light.a = CUSTOM1.x * dying;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}

float bear(vec2 p) {                                                   // one of them, cast in a mould: a height, 0 where there is none
	float x = abs(p.x), h = 0.0;
	float hd = 1.0 - length((p - vec2(0.0, 0.165)) / vec2(0.185, 0.165));
	float ear = 1.0 - length((vec2(x, p.y) - vec2(0.135, 0.305)) / 0.072);
	float bd = 1.0 - length((p - vec2(0.0, -0.120)) / vec2(0.205, 0.225));
	float arm = 1.0 - length((vec2(x, p.y) - vec2(0.205, -0.030)) / vec2(0.090, 0.085));
	float leg = 1.0 - length((vec2(x, p.y) - vec2(0.150, -0.300)) / vec2(0.105, 0.095));
	h = max(max(sqrt(max(hd, 0.0)), sqrt(max(ear, 0.0)) * 0.7), max(sqrt(max(bd, 0.0)) * 1.05, max(sqrt(max(arm, 0.0)) * 1.0, sqrt(max(leg, 0.0)) * 1.0)));
	float mz = 1.0 - length((p - vec2(0.0, 0.115)) / vec2(0.080, 0.060));
	h += 0.30 * sqrt(max(mz, 0.0));
	h -= 0.55 * smoothstep(0.026, 0.012, length(vec2(x - 0.072, p.y - 0.195)));
	return h;
}
// sugar: grains of three sizes, each a small stone with its own facet. xy which way it leans, z whether there is one, w how light it is.
// Where one would be less than a dot of the screen it is only a paler skin.
vec4 sugar_(vec2 p, float px, float much) {
	vec4 s = vec4(0.0);
	for (int k = 0; k < 3; k++) {
		float f = k == 0 ? 6.0 : k == 1 ? 9.3 : 14.7;
		vec2 g = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * p * f + float(k) * 7.7, i = floor(g);
		if (k == 1) { g = p * f + 3.3; i = floor(g); }
		float h = ihash(i + float(k) * 19.0), h2 = ihash(i + 51.0 + float(k) * 7.0);
		vec2 q = fract(g) - 0.5 - 0.17 * vec2(sin(h * 40.0), cos(h * 67.0));
		float a = atan(q.y, q.x) + h * 30.0;
		float R = (0.15 + 0.15 * h2) * (0.90 + 0.10 * cos(a * 5.0));
		float w = px * f;
		float on_ = step(1.0 - 0.80 * much, h2) * smoothstep(R + w * 0.7, R - w * 0.7, length(q));
		on_ = mix(on_, 0.22 * much, smoothstep(0.22, 0.45, w));
		vec2 d = vec2(cos(h * 90.0), sin(h * 90.0));
		vec4 n = vec4(d * 0.42 + q * 1.3, on_, 0.35 + 0.65 * clamp(0.5 + dot(d, vec2(-0.5, 0.6)) + dot(q, vec2(-1.2, 1.4)), 0.0, 1.0));
		s = on_ > 0.0 ? mix(s, n, vec4(on_, on_, 0.0, on_)) + vec4(0.0, 0.0, max(on_ - s.z, 0.0), 0.0) : s;
	}
	return s;
}
// ... and here and there one flashes, a small star
float glint(vec2 p, float px) {
	vec2 g = p * 2.6, i = floor(g);
	float h = ihash(i + 9.0);
	vec2 q = abs(fract(g) - 0.5 - 0.28 * vec2(sin(h * 50.0), cos(h * 71.0)));
	float k = pow(0.5 + 0.5 * sin(clock * (1.1 + h) + h * 60.0), 14.0);
	return k * (smoothstep(0.10, 0.0, length(q)) + smoothstep(0.018 + px, 0.0, min(q.x, q.y)) * smoothstep(0.22, 0.0, max(q.x, q.y)));
}
void fragment() {
	vec3 col = inst.rgb;
	float sd = inst.a * 57.0;
	ivec3 place = block_place(inst.a);
	vec2 tq = face_uv(op + bk_org, on);
	float front = step(0.6, on.z);
	float px = fwidth(op.x) + fwidth(op.y) * 0.5 + 0.0004;
	vec2 p = op.xy;
	vec3 b = body_at(p, 0.24);
	int kd = bk_kind;
	bool up = (place.y & 3) != 0 && bk.y > 0.5;                         // which way its length runs here
	vec2 al = up ? vec2(tq.y, p.x) : vec2(tq.x, p.y);
	float rd = clamp(1.0 + b.z / 0.5, 0.0, 1.0);                         // 0 along its middle, 1 at its skin
	vec2 lean = b.xy * pow(rd, 2.6) * 1.35;                             // a pillow all over
	vec3 c = col;
	float twink = kd == 3 || kd == 6 ? glint(tq, px) : 0.0;
	float gloss = 1.0, clear_ = 0.6, sugar = 0.0, own = 0.0, e = 0.008 + px * 0.4;
	vec3 deep = col * col * 0.8;
	// light goes in at the upper left and comes out thick at the lower right
	float through = clamp(0.42 + dot(b.xy * rd, vec2(0.42, -0.58)) + 0.18 * (1.0 - rd), 0.0, 1.0);
	if (kd == 0) {                                                 // rock: red and white, wound round
		float turnk = al.x * 1.72 + 0.62 * asin(clamp(al.y * 1.95, -0.999, 0.999)) / 1.5708;
		if (bk.y > 0.5 && !(bk_has(bk.y, 1) || bk_has(bk.y, 2) ? !(bk_has(bk.y, 4) || bk_has(bk.y, 8)) : true)) turnk = (tq.x + tq.y) * 1.72;
		float f = fract(turnk);
		float s = smoothstep(0.0, px * 2.0, f - 0.02) * smoothstep(px * 2.0, 0.0, f - 0.50);
		c = mix(vec3(0.96, 0.90, 0.86), col, s);
		float th = smoothstep(px * 1.5, 0.0, abs(f - 0.76) - 0.045);
		c = mix(c, col * 0.85, th);
		lean += (up ? vec2(0.0, 1.0) : vec2(1.0, 0.0)) * 0.10 * sin(turnk * 12.566);
		clear_ = 0.30 + 0.25 * s; gloss = 1.15;
	} else if (kd == 1) {                                          // glass, a ribbon twisted in it
		vec2 m = body_mid(p);
		float r = length(m), a = atan(m.y, m.x);
		float sw = a / 6.2832 * 2.0 + r * 1.15 - 0.05 * sin(r * 9.0);
		float f = abs(fract(sw) - 0.5);
		float w = 0.17 + 0.05 * sin(r * 7.0);
		float rb = smoothstep(w + px * 1.6, w, f);
		c = mix(deep * 0.55 + col * 0.25, col, 0.35 + 0.65 * through);
		c = mix(c, mix(vec3(0.75, 0.90, 1.0), vec3(1.0), smoothstep(w, 0.0, f)), rb * 0.86 * smoothstep(0.98, 0.70, max(abs(m.x), abs(m.y)) * (bk.y > 0.5 ? 1.0 : 2.0) + 0.02));
		lean += (up ? vec2(1.0, 0.0) : vec2(1.0, 0.0)) * 0.0;
		vec2 bg = tq * 4.2, bi = floor(bg);                            // air in it
		float h = ihash(bi + 70.0), br = length(fract(bg) - 0.5 - 0.25 * vec2(sin(h * 40.0), cos(h * 60.0))) - 0.05 - 0.05 * fract(h * 7.0);
		if (h > 0.62) c += vec3(0.8, 0.95, 1.0) * smoothstep(0.035, 0.0, abs(br)) * 0.6 * (1.0 - rb);
		clear_ = 0.95; gloss = 1.5;
	} else if (kd == 2) {                                          // humbug: stripes pulled to its corners
		float v = al.x * 2.0 + 0.9 * al.y * al.y * sign(sin(al.x * 6.2832)) * 0.4 + 0.10 * sin(al.y * 7.0);
		float f = abs(fract(v) - 0.5);
		float s = smoothstep(0.175 - px * 1.5, 0.175 + px * 1.5, f);
		c = mix(vec3(0.24, 0.055, 0.008), col, s);
		c = mix(c, vec3(1.0, 0.93, 0.62), smoothstep(px * 1.5, 0.0, abs(f - 0.36) - 0.030) * 0.9);
		c *= 0.92 + 0.14 * vnoise(vec2(al.y * 30.0, al.x * 4.0));
		lean += (up ? vec2(0.0, 1.0) : vec2(1.0, 0.0)) * -0.20 * sin(v * 6.2832) * 0.6;
		clear_ = 0.45; gloss = 1.35;
	} else if (kd == 3) {                                          // a gum in sugar
		c = mix(deep * 0.55 + col * 0.15, col * 1.12 + vec3(0.02, 0.05, 0.04), through);
		vec4 gr = sugar_(tq, px, 1.0);
		sugar = gr.z * (0.55 + 0.45 * smoothstep(0.30, 0.0, rd - 0.55));
		c = mix(c, mix(col, vec3(1.0), 0.62), sugar * (0.28 + 0.42 * gr.w));
		lean += gr.xy * sugar;
		clear_ = 0.75; gloss = 0.35;
	} else if (kd == 4) {                                          // liquorice: black, white, its own colour, laid flat
		float y = (b.z + 0.5) * 2.0;                                      // 0 the middle, 1 the skin: the layers go round with it
		float s1 = smoothstep(0.24 + px * 2.0, 0.24 - px * 2.0, y), s2 = smoothstep(0.56 - px * 2.0, 0.56 + px * 2.0, y) ;
		vec3 fond = col * (0.92 + 0.14 * vnoise(tq * 26.0));
		c = mix(vec3(0.97, 0.92, 0.95) * (0.94 + 0.10 * vnoise(tq * 24.0)), fond, s2);
		c = mix(c, vec3(0.022, 0.012, 0.020), s1);
		float ed = min(abs(y - 0.24), abs(y - 0.56));
		c *= 1.0 - 0.35 * smoothstep(0.05, 0.0, ed);
		lean += b.xy * (smoothstep(0.07, 0.0, abs(y - 0.24)) - smoothstep(0.07, 0.0, abs(y - 0.56))) * 0.5;
		clear_ = 0.10; gloss = mix(0.45, 1.2, s1);
	} else if (kd == 5) {                                          // bears
		float h = bear(p), hx = bear(p + vec2(e, 0.0)), hy = bear(p + vec2(0.0, e));
		float on_ = smoothstep(0.0, 0.10, h);
		vec2 g = -clamp(vec2(hx - h, hy - h) / e * 0.085, vec2(-1.5), vec2(1.5));
		lean = mix(lean, g, on_ * 0.92);
		float th = clamp(0.38 + dot(g, vec2(0.45, -0.60)) + 0.25 * h, 0.0, 1.0);
		c = mix(deep * 0.35 + col * 0.08, col * 0.55, through);                         // the slab they stand on
		c = mix(c, mix(deep * 0.7 + col * 0.30, col * 1.05 + vec3(0.10, 0.12, 0.0), th), on_);
		c *= 1.0 - 0.45 * smoothstep(0.12, 0.0, h) * smoothstep(-0.001, 0.02, h + 0.001) * step(0.001, h);
		clear_ = 0.55 + 0.35 * on_; gloss = 1.1;
	} else {                                                       // slices of orange, in jelly and sugar
		float r = length(p), a = atan(p.y, p.x) / 6.2832 + 0.02 * sd;
		float seg = abs(fract(a * 8.0) - 0.5);                            // 0 the middle of one, 0.5 between two
		float gap = (0.5 - seg) * 6.2832 / 8.0 * r;
		float in_ = smoothstep(0.012, 0.012 + px * 1.5, gap - 0.004) * smoothstep(0.332 + px, 0.332 - px, r) * smoothstep(0.035, 0.035 + px * 1.5, r);
		float pulp = vnoise(vec2(a * 60.0, r * 11.0));
		vec3 flesh = mix(col * vec3(1.0, 0.52, 0.30), col * vec3(1.05, 1.15, 1.2) + vec3(0.0, 0.06, 0.0), clamp(through * 0.7 + 0.5 * pulp, 0.0, 1.0));
		vec3 pith = vec3(1.0, 0.86, 0.62);
		c = mix(pith, flesh, in_);
		float rind = smoothstep(0.395 - px, 0.395 + px, r);
		c = mix(c, col * 0.92, rind);
		c = mix(c, col * 0.55, rind * smoothstep(-0.05, 0.0, b.z));
		lean = mix(lean * 0.7, lean + vec2(cos(a * 6.2832), sin(a * 6.2832)) * (smoothstep(0.05, 0.0, abs(r - 0.36)) * 0.5), 0.8);
		vec4 gr = sugar_(tq, px, 0.42);
		sugar = gr.z * mix(0.45, 0.9, rind);
		c = mix(c, vec3(1.0, 0.95, 0.88), sugar * (0.25 + 0.40 * gr.w));
		lean += gr.xy * sugar * 0.8;
		clear_ = mix(0.25, 0.85, in_); gloss = mix(0.7, 1.2, in_);
	}
	vec3 n = normalize(vec3(lean, 1.0));
	if (front < 0.5) {
		c = mix(c, col * (0.7 + 0.3 * op.z), kd == 5 || kd == 6 || kd == 1 ? 1.0 : 0.0);
		if (kd == 4) c = abs(op.z) < 0.12 ? vec3(0.03, 0.015, 0.03) : abs(op.z) < 0.30 ? vec3(0.95, 0.90, 0.93) : col;
		n = on;
	} else NORMAL = RELIEF(n);
	// lamps in it: a window with its bars, a second light low on the right; what is clear is lit all through
	vec3 h1 = normalize(vec3(-0.46, 0.60, 0.80));
	vec2 wq = (n.xy - vec2(-0.40, 0.46)) * vec2(1.0, 0.86);
	float win = smoothstep(0.17, 0.13, max(abs(wq.x), abs(wq.y))) * (1.0 - 0.8 * smoothstep(0.028, 0.012, min(abs(wq.x), abs(wq.y))));
	float g1 = pow(max(dot(n, h1), 0.0), 38.0), rim = pow(max(dot(n, normalize(vec3(0.62, -0.48, 0.62))), 0.0), 10.0);
	float tw = twink * sugar;
	vec3 EMI = c * (0.16 + clear_ * (0.16 + 0.34 * through) + 0.05 * heat * beat * 0.5) + col * rim * clear_ * 0.55;
	EMI += vec3(1.0, 0.97, 0.95) * front * (gloss * (win * 0.34 + g1 * 0.20) + tw * 0.9);
	EMI += col * clear_ * heat * 0.045 * (0.6 + 0.4 * sin(clock * 3.0 + (op.x + bk_org.x) * 0.8 + (op.y + bk_org.y) * 0.9));
	vec3 ALB = c * (1.0 - 0.38 * clear_);
	ROUGHNESS = mix(0.75, 0.14, clamp(gloss, 0.0, 1.0));
	SPECULAR = 0.6;
	if (dying > 0.5) {
		bool gum = kd == 3 || kd == 5 || kd == 6;
		if (bk_light.a > 0.5) { ALB = mix(col, vec3(1.0), 0.10); EMI = ALB * 0.28; }
		if (!gum) {
			float cr = smoothstep(0.03, 0.0, abs(vnoise(op.xy * 5.0 + sd) - 0.5)) * smoothstep(0.0, 0.10, crack) * smoothstep(0.30, 0.16, crack);
			EMI += vec3(1.0) * cr * 1.0 + (col * 0.6 + 0.4) * 1.1 * exp(-abs(crack - 0.14) * 40.0);
		} else EMI += col * 0.55 * smoothstep(0.0, 0.42, crack) + (col + 0.3) * 1.0 * exp(-abs(crack - 0.44) * 36.0);
	}
	block_fire(ALB, EMI, tq, sd, smoothstep(-0.3, 0.0, b.z), armed * step(0.9, piece));
	EMI += col * piece * 0.10;
	EMI = mix(EMI, inst.rgb * 1.6 + 0.35, turn * 0.8);
	block_even(ALB, EMI);
	block_end(ALB, EMI, op, on);
	ALBEDO = ALB;
	EMISSION = EMI;
}
