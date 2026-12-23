shader_type spatial;
render_mode cull_back, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a its place in its piece (block_place)
varying flat vec4 att_;
#define turn att_.w
#define at_ att_.xyz      // its number in the piece from the head on, the piece's own number, a seed
varying flat vec3 mid_;
varying vec4 op_;
#define op op_.xyz
#define rise op_.w
varying vec3 on;
varying vec3 wn;
// Each piece is somebody: a sheet of light with folds in it and a ragged hem, and the face that goes with what they were. 0 one who was
// wrapped up well, 1 a fat one, 2 one in lace who finds it funny, 3 one with one eye, 4 one who was mended, 5 a gentleman, 6 one in chains.
// They doze, and look up when the piece comes near; cut off from its head a rest finds a face of its own.

void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	vec3 mid = MODEL_MATRIX[3].xyz;
	mid_ = mid;
	ivec3 pl = block_place(inst.a);
	at_ = vec3(float(pl.x), float(pl.z), bk_h(float(pl.z) * 0.37 + float(bk_kind) * 0.11 + 0.2));
	vec3 v = block_weld(VERTEX, op);
	rise = 0.0;
	if (bk_who < 2 && dying < 0.5) {
		vec2 w = op.xy + bk_org.xy;
		float loose = bk_has(bk.y, 2) ? 0.0 : smoothstep(0.1, -0.5, op.y);
		float t = clock * (bk_who == 1 ? 5.0 : 1.6);
		v.z += (0.05 + 0.05 * loose) * sin(w.x * 5.0 + t + at_.z * 9.0) * step(0.0, op.z);
		if (bk_who == 1) v.x += 0.055 * sin(t + w.y * 2.6) * smoothstep(0.6, -0.8, op.y);
	}
	if (dying > 0.5) {
		// torn out of the row and up the chimney, long and thin, howling
		float s = bk_h(mid.x * 0.137 + floor(mid.y) * 0.713 + 0.31);
		float k = clamp(bk2.y * 1.18 - 0.18 * s, 0.0, 1.0);
		rise = k;
		float a = 0.5 + op.y;                                      // its head goes first
		float up = k * k * (3.0 + 17.0 * a) + 0.35 * sin(min(k * 6.0, 1.57)) * a;
		float thin = mix(1.0, 0.30 + 0.45 * a, smoothstep(0.1, 0.6, k));
		v.x = v.x * thin + (0.75 * sin(k * 9.0 + s * 30.0 - a * 2.2) + 0.4 * sin(k * 17.0 + s * 9.0)) * k * 1.2;
		v.z = v.z * thin + 1.4 * smoothstep(0.0, 0.12, k) + 1.5 * k;
		v.y += up;
		v *= mix(1.0, 1.15, smoothstep(0.0, 0.1, k));
	}
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	wn = normalize(mat3(MODEL_MATRIX) * bn);
	bk_light.a = CUSTOM1.x * dying;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, wn, step(0.9, piece));
}
float seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }
float ell(vec2 p, vec2 r) { return (length(p / r) - 1.0) * min(r.x, r.y); }
float in_(float d, float px) { return clamp(0.5 - d / px, 0.0, 1.0); }
void fragment() {
	vec3 col = inst.rgb;
	vec2 p = face_xy(op, on), tq = face_uv(op + bk_org, on);
	bool face = on.z > 0.5, front = face || bk.y < 0.5;
	vec2 o = face ? op.xy : p;
	vec2 oq = face ? block_in(op).xy : p;
	float px = (fwidth(tq.x) + fwidth(tq.y)) * 0.8 + 0.001;
	bool wu = bk_has(bk.y, 1), wd = bk_has(bk.y, 2), wl = bk_has(bk.y, 4), wr = bk_has(bk.y, 8);
	int welds = int(wu) + int(wd) + int(wl) + int(wr);
	float s = at_.z, sp = bk_who == 1 ? 5.0 : 1.6;
	vec3 ink = col * col * 0.035 + vec3(0.004, 0.003, 0.008), pale = mix(col, vec3(1.0), 0.62);
	// what it is cut like: round shoulders, a hem in rags
	vec2 q2 = vec2(abs(oq.x), max(oq.y, 0.0));
	float sd = length(max(q2 - 0.22, 0.0)) - 0.262;
	float wv = 0.040 * sin(tq.x * 13.0 + clock * sp + s * 9.0) + 0.030 * sin(tq.x * 29.0 - clock * sp * 1.3) + 0.045 * (vnoise(vec2(tq.x * 6.0 + s * 30.0, 2.0)) - 0.5);
	float hem = -oq.y - 0.415 - wv;
	sd = max(sd, hem);
	// one alone, or thrown: no sheet with a hem but a wisp, that leans, with two short arms and a tail that curls away under it
	bool lone = front && (welds == 0 || dying > 0.5);
	vec2 lo = o;
	if (lone) {
		float ld = fract(s * 5.3 + float(bk_kind) * 0.5 + 0.1) < 0.5 ? 1.0 : -1.0, la = 0.24 * ld;
		lo = vec2(o.x * cos(la) + o.y * sin(la), o.y * cos(la) - o.x * sin(la));
		float t = clamp((0.14 - lo.y) / 0.62, 0.0, 1.0);
		float tx = ld * 0.30 * t * t + 0.035 * sin(t * 5.0 - clock * sp * 1.5 + s * 9.0) * t;
		sd = min(length(lo - vec2(0.0, 0.14)) - 0.290, max(abs(lo.x - tx) - 0.290 * (1.0 - pow(t, 1.25)), lo.y - 0.14) * 0.86);
		float wa = 0.04 * sin(clock * sp * 1.7 + s * 20.0);
		sd = min(sd, seg(vec2(abs(lo.x), lo.y), vec2(0.20, -0.06), vec2(0.385, 0.05 + wa * sign(lo.x))) - 0.052);
		hem = -9.0;
	}
	// the sheet: folds that fall from its shoulders, light from inside, the moon from above
	vec2 fq = vec2(tq.x + 0.22 * (vnoise(tq * vec2(1.7, 0.7) + s * 20.0) - 0.5) * 2.0, tq.y);
	float fo = sin(fq.x * 9.5 + s * 11.0 + 0.7 * sin(tq.y * 1.9 + clock * 0.6 + s * 5.0));
	float f2 = sin(fq.x * 21.0 + s * 5.0 + 1.3 * sin(tq.y * 1.3 + s));
	float low = smoothstep(0.5, -0.5, oq.y);
	float fold = (0.70 * fo + 0.30 * f2) * (0.35 + 0.65 * low);
	float core = smoothstep(0.02, -0.30, sd);
	vec3 c = mix(col * 0.36, col * 0.92, 0.42 + 0.30 * core + 0.24 * fold);
	c += pale * 0.16 * smoothstep(0.35, 1.0, fold + 0.35 * core);
	c += pale * 0.42 * smoothstep(-0.10, -0.015, sd) * (0.55 + 0.45 * smoothstep(-0.3, 0.5, oq.y));                // its edge is where the light comes through
	c *= 0.90 + 0.10 * sin(clock * 1.3 + s * 30.0) + 0.05 * beat * heat;
	vec3 bare = c;
	// what each of them wears
	if (bk_kind == 0) {                                      // wrappings
		float y = tq.y * 3.4 + 0.55 * sin(tq.x * 2.2 + floor(tq.y * 1.7) * 2.0) + 0.25 * sin(tq.x * 4.1);
		float w = abs(fract(y) - 0.5);
		c *= 0.72 + 0.42 * smoothstep(0.50, 0.30, w) + 0.12 * hash21(vec2(floor(y) + 50.0, 3.0));
		c = mix(c, ink * 2.0 + col * 0.10, smoothstep(0.455 - px * 3.0, 0.49, w) * 0.85);
	} else if (bk_kind == 1) {                               // spots
		vec2 g = tq * 2.5;
		g.x += 0.5 * mod(floor(g.y), 2.0);
		c = mix(c, c * 0.55 + pale * 0.36, in_(length(fract(g) - 0.5) - 0.17, px * 2.5) * 0.75);
	} else if (bk_kind == 2) {                               // lace
		vec2 g = vec2(tq.x + tq.y, tq.x - tq.y) * 3.0;
		vec2 f = fract(g) - 0.5;
		c = mix(c, pale * 0.95, max(in_(0.5 - max(abs(f.x), abs(f.y)) - 0.075, px * 3.0), in_(abs(length(f) - 0.20) - 0.045, px * 3.0)) * 0.50);
		c = mix(c, col * 0.30, in_(length(f) - 0.10, px * 3.0) * 0.5);
	} else if (bk_kind == 3) {                               // rings that go out from the eye, on and on
		float r = length(o) * 5.2 - clock * 0.35;
		c = mix(c, col * 0.26, smoothstep(0.24, 0.30, abs(fract(r + 0.2 * sin(atan(o.y, o.x) * 3.0)) - 0.5)) * 0.50);
	} else if (bk_kind == 4) {                               // patches, sewn on
		vec2 g = tq * 1.35 + 0.35 + s, id = floor(g), f = abs(fract(g) - 0.5);
		float h = hash21(id + 70.0), m = max(f.x, f.y);
		vec3 pc = h < 0.35 ? pale * 0.72 : h < 0.65 ? col * 0.38 : c;
		c = mix(c, pc * (0.8 + 0.35 * core + 0.18 * fold) * (h < 0.35 ? 0.80 + 0.20 * step(0.5, fract((tq.x + tq.y) * 6.0)) : 1.0), in_(m - 0.40, px * 1.4));
		float al2 = f.x > f.y ? g.y : g.x;
		c = mix(c, h < 0.35 ? ink : pale, in_(abs(m - 0.36) - 0.020, px * 1.4) * step(0.45, fract(al2 * 7.0)) * step(h, 0.65));
	} else if (bk_kind == 5) {                               // a good tweed
		vec2 g = tq * 4.0;
		float a = step(0.5, fract(g.x)), b = step(0.5, fract(g.y));
		c *= 0.78 + 0.16 * (a + b);
		c = mix(c, pale * 0.8, max(in_(abs(fract(tq.x + 0.13) - 0.5) - 0.012, px), in_(abs(fract(tq.y + 0.37) - 0.5) - 0.012, px)) * 0.55);
	} else {                                                 // chains
		float d = (tq.x + tq.y * 0.55) * 1.0, u = (tq.y - tq.x * 0.55) * 1.0;
		float ln = fract(d * 1.0 + 0.08 * sin(u * 3.0)) - 0.5;
		float k = fract(u * 3.2), odd = mod(floor(u * 3.2), 2.0);
		vec2 l = vec2(ln, (k - 0.5) / 3.2);
		float ch = odd < 0.5 ? abs(length(l * vec2(1.0, 0.62)) - 0.085) - 0.026 : max(abs(l.x) - 0.028, abs(l.y) - 0.20);
		c = mix(c, ink, in_(ch - 0.018, px) * 0.8);
		c = mix(c, mix(vec3(0.16, 0.17, 0.20), vec3(0.85, 0.88, 0.95), smoothstep(-0.05, 0.10, l.y - l.x * 0.8)), in_(ch, px));
	}
	c = mix(bare, c, 0.72);                                      // (woven of light, not of wool)
	c = mix(c, col * 0.30 + pale * 0.05, smoothstep(0.0, -0.46, oq.y) * (wd ? 0.0 : 0.55));               // and it thins out towards its hem
	c += pale * 0.10 * exp(-dot(o, o) * 7.0) * step(at_.x, 0.5);
	if (!front) c *= on.y > 0.5 ? 1.05 : 0.45;
	// -- the face ---------------------------------------------------------------------------------------------------------
	bool head = !bk_has(bk.y, block_place(inst.a).y) || at_.x < 0.5;
	vec2 fc = vec2(0.0, 0.02);
	float z = 1.14;
	bool has = head;
	if (bk_kind == 1 && welds == 2 && (wu || wd) && (wl || wr)) { fc = vec2(wr ? 0.5 : -0.5, wu ? 0.5 : -0.5); z = 1.75; has = true; }
	if (lone) { fc = vec2(0.0, 0.10); z = 0.96; }
	if (has && front) {
		vec2 q = ((lone ? lo : o) - fc) / z;
		float fp = px / z;
		vec2 to = bk_who == 1 ? vec2(0.35 * sin(clock * 0.9 + s * 9.0), -0.8) : (piece_at.xy - mid_.xy - fc) * 0.12;
		if (bk_who == 2) to = vec2(-0.7, 0.1);
		to /= max(length(to), 1.0);
		float near = bk_who > 0 ? 1.0 : clamp(1.35 - 0.10 * length(piece_at.xy - mid_.xy) + 0.30 * heat, 0.0, 1.0);
		float hs = fract(s * 7.7 + mid_.x * 0.31 + float(bk_kind) * 0.17);
		float wake = bk_who > 0 ? 1.0 : smoothstep(0.35, 0.75, near + 0.35 * sin(clock * 0.31 + hs * 6.28));
		wake = max(wake, mood.x);
		wake *= 1.0 - step(fract(clock * 0.21 + hs), 0.028);                                                         // they blink
		float howl = max(dying, mood.z * 0.7);
		if (dying > 0.5) { to = vec2(0.0, 0.6); wake = 1.35; }
		float open = max(wake, 0.0);
		vec3 lite = mix(pale, vec3(1.0, 1.0, 0.92), 0.6) * 1.15;
		// (each: its eyes)
		vec2 ee = vec2(0.150, 0.085), er = vec2(0.072, 0.090);
		if (bk_kind == 1) { ee = vec2(0.135, 0.06); er = vec2(0.055, 0.066); }
		if (bk_kind == 2) { ee = vec2(0.145, 0.10); er = vec2(0.070, 0.070); }
		if (bk_kind == 6) { ee = vec2(0.150, 0.075); er = vec2(0.085, 0.080); }
		// a little less of what it wears, where its face is
		c = mix(c, mix(col * 0.80, pale, 0.18) * (0.85 + 0.15 * fold), in_(length(q * vec2(0.92, 1.0) - vec2(0.0, -0.02)) - 0.285, 0.10) * (bk_kind == 0 ? 0.55 : 0.80));
		if (bk_kind == 3) {
			vec2 e = q - vec2(0.0, 0.055);
			float r = length(e / vec2(1.0, max(0.12, min(open, 1.1))));
			c = mix(c, ink, in_(open < 0.2 ? max(abs(e.y + 0.10 - 1.8 * e.x * e.x) - 0.016, abs(e.x) - 0.17) : length(e) - 0.190, fp) * 0.85);
			c = mix(c, vec3(0.94, 0.97, 0.90), in_(r - 0.165, fp) * step(0.2, open));
			vec2 i = e - to * 0.065;
			float ir = length(i);
			float cut = in_(r - 0.165, fp) * step(0.2, open);
			c = mix(c, mix(col * 0.55, vec3(0.9, 0.5, 0.1), 0.5 + 0.5 * sin(atan(i.y, i.x) * 14.0) * 0.6), in_(ir - 0.092, fp) * cut);
			c = mix(c, vec3(0.0), in_(ir - 0.050, fp) * cut);
			c = mix(c, vec3(1.0), in_(length(i - vec2(-0.03, 0.035)) - 0.020, fp) * cut);
			c = mix(c, ink, in_(ell(q - vec2(0.0, -0.225), vec2(0.045 + 0.03 * howl, 0.030 + 0.085 * howl)), fp));
		} else {
			for (int i = 0; i < 2; i++) {
				float sg = i == 0 ? -1.0 : 1.0;
				vec2 e = q - vec2(sg * ee.x, ee.y);
				if (bk_kind == 4 && i == 0 && howl < 0.5) {          // sewn shut
					vec2 a = abs(e);
					c = mix(c, ink, in_(max(abs(a.x - a.y) * 0.707 - 0.020, max(a.x, a.y) - 0.068), fp));
					continue;
				}
				float d = ell(e, er * vec2(1.0, max(open, 0.16)));
				if (bk_kind == 6) d = max(d, (e.y - 0.030 - e.x * sg * 0.55) * 0.87);            // scowling
				c = mix(c, ink, in_(d, fp));
				c = mix(c, lite, in_(length((e - to * er * 0.42) * vec2(1.0, 1.0)) - 0.030, fp) * step(0.3, open));
				if (bk_kind == 6) c = mix(c, ink, in_(seg(e, vec2(sg * 0.10, 0.115), vec2(-sg * 0.085, 0.020)) - 0.020, fp));
			}
			if (howl > 0.5) c = mix(c, ink, in_(ell(q - vec2(0.0, -0.17), vec2(0.085, 0.130)), fp));
			else if (bk_kind == 0) c = mix(c, ink, in_(ell(q - vec2(0.0, -0.165), vec2(0.050, 0.075 + 0.02 * sin(clock * 1.7 + hs * 9.0))), fp));
			else if (bk_kind == 1) {
				c = mix(c, vec3(1.0, 0.45, 0.62), in_(length(abs(q) * vec2(0.8, 1.0) - vec2(0.165, 0.045)) - 0.040, fp * 3.0) * step(q.y, 0.0) * 0.55);
				float m = abs(length(q - vec2(0.0, -0.035)) - 0.070) - 0.013;
				c = mix(c, ink, in_(max(m, q.y + 0.062), fp));
			} else if (bk_kind == 2) {                               // a grin from ear to ear
				float m = max(length(q - vec2(0.0, 0.02)) - 0.235, 0.150 - length((q - vec2(0.0, 0.080)) * vec2(0.86, 1.0)));
				m = max(m, q.y + 0.035);
				c = mix(c, ink, in_(m, fp));
				c = mix(c, lite * 0.92, in_(m + 0.018, fp) * smoothstep(0.10, 0.16, abs(fract(q.x * 14.0) - 0.5)) * smoothstep(0.004, 0.012, abs(length(q - vec2(0.0, 0.05)) - 0.200)));
			} else if (bk_kind == 4) {
				float y = q.y + 0.155 - 0.02 * sin(q.x * 20.0);
				c = mix(c, ink, in_(max(abs(y) - 0.011, abs(q.x) - 0.155), fp));
				c = mix(c, ink, in_(max(abs(fract(q.x * 13.0) - 0.5) / 13.0 - 0.009, max(abs(y) - 0.040, abs(q.x) - 0.155)), fp));
			} else if (bk_kind == 5) {                               // a moustache, an eyeglass on its string
				vec2 m = vec2(abs(q.x), q.y + 0.095);
				float mo = ell(vec2(m.x - 0.085, m.y + 0.03 - 0.35 * max(m.x - 0.09, 0.0) * 1.8), vec2(0.105, 0.040 * (1.0 - smoothstep(0.10, 0.22, m.x) * 0.75)));
				c = mix(c, ink, in_(mo, fp));
				c = mix(c, vec3(1.0, 0.80, 0.32), in_(abs(length(q - vec2(ee.x, ee.y)) - 0.112) - 0.014, fp));
				c = mix(c, vec3(1.0, 0.80, 0.32), in_(abs(q.x - 0.262 - 0.012 * sin(q.y * 22.0 + clock * 2.0)) - 0.007, fp) * step(q.y, 0.06) * step(-0.36, q.y));
				c += vec3(0.5) * in_(abs(q.x - ee.x + (q.y - ee.y) * 0.6 - 0.03) - 0.012, fp) * in_(length(q - ee) - 0.10, fp) * 0.6;
			} else {                                                 // teeth
				float m = max(abs(q.y + 0.155 - 0.25 * q.x * q.x * 4.0 * 0.6) - 0.042, abs(q.x) - 0.150);
				c = mix(c, ink, in_(m, fp));
				c = mix(c, lite, in_(max(abs(abs(q.x) - 0.085) * 2.4 + (-0.128 - q.y) - 0.066, q.y + 0.118), fp));
			}
		}
	}
	// beyond its edge: the dark, and what light it gives off
	if (front) {
		float out_ = in_(-sd, px);
		vec3 dk = ink * 0.8 + col * 0.20 * exp(-max(sd, 0.0) * 16.0);
		c = mix(c, dk, out_);
		c += pale * 0.30 * smoothstep(0.018 + px, 0.0, abs(hem)) * step(sd, 0.02) * (wd ? 0.0 : 1.0);
	}
	c += col * piece * (0.10 + 0.05 * sin(clock * 6.0));
	if (piece > 0.9 && bk_who == 1) {                           // it comes out of nowhere
		float f = smoothstep(18.4, 20.6, piece_at.y) * 0.75;
		float n = vnoise(tq * 4.0 + vec2(0.0, clock * 1.5)) * 0.7 + vnoise(tq * 9.0) * 0.3;
		c += pale * 1.3 * smoothstep(0.10, 0.0, abs(n - f)) * step(0.01, f);
		if (n < f - 0.05) c = col * 0.12;
	}
	if (dying > 0.5) {
		float n = vnoise(op.xy * 4.0 + s * 40.0 + vec2(0.0, -rise * 6.0)) * 0.65 + vnoise(op.xy * 9.0 + s * 20.0) * 0.35;
		float g = smoothstep(0.35, 1.0, rise) * 1.05 + 0.30 * smoothstep(0.0, -0.5, op.y) * rise;
		if (n < g - 0.06 || !face || sd > 0.012) discard;
		c = mix(c, vec3(0.65, 1.0, 0.88), 0.35 * rise) * (1.0 + 0.5 * (1.0 - rise));
		c += vec3(0.6, 1.0, 0.85) * smoothstep(0.07, 0.0, abs(n - g)) * step(0.01, g);
		c = mix(c, vec3(1.0), smoothstep(0.08, 0.0, bk2.y) * 0.75);
	}
	// armed: the piece burns
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) {
		float edge = block_edge(op);
		float f = fbm(face_uv(op, on) * 3.0 + vec2(at_.z * 57.0, -clock * 3.0));
		vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), f) * (1.2 + 1.6 * edge * edge) * (0.8 + 0.3 * sin(clock * 14.0));
		c = mix(c, fire * 0.6, ar * (0.35 + 0.45 * f));
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = vec3(0.0), emi = max(c, 0.0);
	block_end(alb, emi, op, on);
	ALBEDO = alb + emi;
}
