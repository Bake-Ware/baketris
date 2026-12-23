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
varying vec4 op_;
#define op op_.xyz
#define flake op_.w      // a clear: how far this bit is snow by now
varying vec3 on;
varying vec3 wn;
varying flat float glit;
// Little glazed houses, every piece one: walls of its colour, lit windows, each of the seven built another way; on whatever lies open there is
// snow, thick and round. A clear is a shake: they go to flakes and glitter that whirl round in the glass.
global uniform vec4 gust;     // x a thing has landed (1, going), yz where
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	pt_.xyz = vec3(block_place(inst.a));                             // plc
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	flake = 0.0; glit = 0.0;
	vec3 mid = MODEL_MATRIX[3].xyz;
	vec3 v = block_weld(VERTEX, op);
	if (dying > 0.5) {
		float r1 = bk_h(CUSTOM0.w + inst.a * 7.0 + 0.13 + mid.x), r2 = bk_h(CUSTOM0.w * 1.7 + inst.a * 3.0 + 0.71 + mid.x), r3 = bk_h(CUSTOM0.w * 2.3 + 0.37 + mid.x);
		float k = bk2.y;
		glit = r3;
		vec3 c = CUSTOM0.xyz, d = normalize(v - c + 0.0001);
		flake = smoothstep(0.02, 0.18 + 0.10 * r1, k);
		float go = smoothstep(0.06, 0.30, k), t = max(k - 0.06, 0.0) * 1.7;
		float r = mix(0.24, 0.060 + 0.110 * r2 * r2, flake) * (1.0 - smoothstep(0.80, 1.0, k));
		v = c + d * r + vec3(sin(k * 110.0), 0.0, 0.0) * 0.05 * (1.0 - go);
		// round the middle of the glass, up, and wider
		vec3 w = v + vec3(mid.x, 0.0, 0.0);
		float an = go * t * (3.2 + 3.4 * r1), rad = 1.0 + go * t * (0.7 + 0.9 * r2);
		vec2 q = vec2(w.x * rad + (r1 - 0.5) * 2.0 * go * t, w.z + (r2 - 0.2) * 5.0 * go * t);
		q = vec2(q.x * cos(an) + q.y * sin(an), q.y * cos(an) - q.x * sin(an));
		v = vec3(q.x - mid.x, w.y + go * (6.5 * t * r3 + 0.8 * sin(t * 5.0 + r1 * 9.0)) - 1.2 * t * t, q.y * 0.9 + 1.0 * go);
		bn = mix(bn, d, flake);
	}
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	wn = normalize(mat3(MODEL_MATRIX) * bn);
	bk_light.a = 0.0;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, wn, step(0.9, piece));
}
float bxx(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float arch(vec2 p, vec2 b) { return p.y > b.y - b.x ? length(vec2(p.x, p.y - b.y + b.x)) - b.x : max(abs(p.x) - b.x, -p.y - b.y); }
void fragment() {
	vec3 col = inst.rgb, n = normalize(wn);
	float px = fwidth(op.x) + fwidth(op.y);
	vec2 p = op.xy, tq = op.xy + bk_org.xy;
	vec3 bq = block_in(op);
	vec2 a = abs(bq.xy);
	vec3 snow = vec3(0.93, 0.96, 1.0), cream = vec3(1.0, 0.93, 0.80), c;
	bool open_ = !bk_has(bk.x, 1), flat_ = on.z > 0.55;
	bool pu = bk_has(bk.y, 1), pd = bk_has(bk.y, 2), pl = bk_has(bk.y, 4), pr = bk_has(bk.y, 8);
	if (flake > 0.5) {
		float s = step(0.62, glit);
		vec3 g = mix(snow, mix(vec3(1.0, 0.80, 0.36), col, 0.45), s);
		float tw = pow(0.5 + 0.5 * sin(clock * 21.0 + glit * 300.0), 6.0);
		c = g * (0.62 + 0.45 * max(n.y * 0.6 + n.z * 0.5, 0.0)) + s * tw * vec3(1.0, 0.95, 0.8) * 1.2;
	} else if (!flat_) {
		c = (on.y > 0.5 ? (open_ ? snow : col * 0.6) : col * (on.y < -0.5 ? 0.30 : 0.48));
	} else {
		// the wall
		float mat_ = 1.0, h = float((plc.x * 7 + plc.z * 5 + bk_kind * 3) % 11) / 11.0;
		vec3 wall = mix(col, col * col * 1.15, 0.30), trim = mix(cream, col, 0.12);
		vec2 w = p; float win = 9.0, bar = 9.0, extra = 9.0; vec3 exc = trim;
		if (bk_kind == 0) {                                          // I: a tower of bricks, narrow windows; a clock on its first storey
			vec2 q = tq * vec2(5.0, 9.0); q.x += 0.5 * mod(floor(q.y), 2.0); vec2 f = abs(fract(q) - 0.5);
			wall *= 0.90 + 0.18 * ihash(floor(q)); wall = mix(wall, col * 0.52, smoothstep(0.40, 0.48, max(f.x * 0.98, f.y)));
			if (plc.x == 0) { float r = length(p); exc = mix(cream, vec3(0.06, 0.04, 0.08), smoothstep(px, -px, min(max(abs(p.x) - 0.018, abs(p.y - 0.08) - 0.10), max(abs(p.y) - 0.018, abs(p.x - 0.06) - 0.08)))); exc = mix(exc, vec3(1.0, 0.75, 0.3) * 0.8, smoothstep(0.225 - px, 0.225, r)); extra = r - 0.27; }
			else { win = arch(p + vec2(0.0, 0.02), vec2(0.115, 0.23)); bar = min(abs(p.x), abs(p.y - 0.02)) - 0.012; }
		} else if (bk_kind == 1) {                                   // O: a shop: below a big window and a striped awning, above two small ones
			if (pu) {
				win = bxx(p + vec2(0.0, 0.14), vec2(0.36, 0.20), 0.02); bar = abs(p.x) - 0.014;
				float aw = 0.20 - 0.045 * abs(sin(tq.x * 15.708)); extra = max(abs(p.y - 0.21) - 0.13 , -(p.y - aw + 0.10)); exc = mix(cream, col * 0.62, step(0.5, fract(tq.x * 2.5))) * (0.75 + 1.0 * (p.y - 0.1));
			} else { vec2 q = vec2(p.x, p.y); win = bxx(q, vec2(0.17, 0.21), 0.02); bar = min(abs(q.x), abs(q.y - 0.03)) - 0.014; }
		} else if (bk_kind == 2) {                                   // T: gables: three windows with round tops, a rose in the middle
			if (plc.x == 1) { float r = length(p), an = atan(p.y, p.x); win = r - 0.25; bar = min(abs(fract(an * 0.95493 + 0.5) - 0.5) / 0.95493 * r - 0.014, abs(r - 0.12) - 0.012); }
			else { win = min(arch(p - vec2(-0.13, 0.0), vec2(0.085, 0.22)), arch(p - vec2(0.13, 0.0), vec2(0.085, 0.22))); bar = abs(p.y) - 0.012; }
			wall *= 0.95 + 0.08 * vnoise(tq * 20.0);
		} else if (bk_kind == 3) {                                   // S: timber framed
			float b = min(abs(p.y + 0.46) - 0.05, max(abs(abs(p.x) - 0.46) - 0.045, 0.0)); float di = max(abs(abs(p.x) - 0.40 + (p.y + 0.46) * 0.75) - 0.035, p.y + 0.10);
			wall = mix(cream, col, 0.80); exc = vec3(0.16, 0.075, 0.035); extra = min(b, di); win = bxx(p - vec2(0.0, 0.12), vec2(0.17, 0.18), 0.01); bar = min(abs(p.x), abs(p.y - 0.12)) - 0.013;
		} else if (bk_kind == 4) {                                   // Z: planks, a round window
			float b = fract(tq.y * 6.0); wall *= 0.72 + 0.34 * smoothstep(0.0, 0.25, b); float r = length(p); win = r - 0.20; bar = min(abs(p.x), abs(p.y)) - 0.014; extra = abs(r - 0.25) - 0.045;
		} else if (bk_kind == 5) {                                   // J: shutters
			win = bxx(p, vec2(0.15, 0.23), 0.01); bar = min(abs(p.x), abs(p.y - 0.05)) - 0.013; extra = bxx(vec2(abs(p.x) - 0.27, p.y), vec2(0.085, 0.24), 0.01); exc = cream * (0.70 + 0.35 * step(0.4, fract(p.y * 11.0)));
		} else {                                                     // L: tiles hung like scales, a dormer's pointed window
			vec2 q = tq * vec2(4.0, 5.0); q.x += 0.5 * mod(floor(q.y), 2.0); vec2 f = vec2(fract(q.x) - 0.5, fract(q.y)); float s = length(vec2(f.x, max(0.55 - f.y, 0.0) )) ; wall *= mix(0.62, 1.08, smoothstep(0.52, 0.40, s)) * (0.92 + 0.14 * ihash(floor(q)));
			win = max(abs(p.x) * 0.80 + p.y * 0.62 - 0.21, max(abs(p.x) - 0.20, -p.y - 0.20)); bar = min(abs(p.x), abs(p.y + 0.02)) - 0.013;
		}
		c = wall * (0.72 + 0.24 * smoothstep(-0.5, 0.5, bq.y));
		c = mix(c, exc, smoothstep(px * 0.6, -px * 0.6, extra));
		// a window: its frame, the light in it, warm; now and then one goes out; all burn when it gets warm
		float seed = ihash(floor(bk_org.xy + 60.0) + vec2(float(plc.z) * 9.0, float(bk_kind)));
		float lit = max(step(0.46, ihash(vec2(seed * 99.0, floor(clock * 0.13 + seed * 9.0)))), smoothstep(1.2, 1.8, heat));
		vec3 gl = mix(vec3(0.045, 0.075, 0.16), mix(vec3(1.0, 0.52, 0.14), vec3(1.0, 0.84, 0.42), smoothstep(0.30, -0.10, length(p - vec2(0.0, -0.06)))) * (1.0 + 0.10 * heat * beat), lit);
		float cat = min(length((p - vec2(0.07, -0.13)) * vec2(1.0, 0.8)) - 0.06, length(p - vec2(0.07, -0.05)) - 0.04); if (seed > 0.86) gl = mix(gl, vec3(0.05, 0.02, 0.03), smoothstep(px, -px, cat));      // somebody sits in one of them
		c = mix(c, trim * 0.95, smoothstep(px * 0.6, -px * 0.6, win - 0.042));
		c = mix(c, gl, smoothstep(px * 0.6, -px * 0.6, win)); c = mix(c, trim, smoothstep(px * 0.6, -px * 0.6, max(bar, win)));
		c += vec3(1.0, 0.55, 0.18) * lit * 0.16 * exp(-max(win, 0.0) * 9.0) * (0.7 + 0.3 * heat);
		// the glaze: round at its edges, one long light
		float e = max(a.x, a.y);
		c *= 1.0 - 0.80 * smoothstep(0.415, 0.485, e);
		c += vec3(0.16) * smoothstep(0.02, 0.0, abs(bq.x + 0.435)) * smoothstep(0.45, 0.2, abs(bq.y));
		// snow on the sill, along every open top, hanging over a little
		if (bk_kind != 1) { float sl = max(abs(p.y + (bk_kind == 0 ? 0.285 : (bk_kind == 5 ? 0.275 : 0.262)) - 0.02 * cos(p.x * 9.0)) - 0.024, abs(p.x) - 0.21); if (win < 8.0) c = mix(c, snow, smoothstep(px, -px, sl)); }
		if (!pu) {
			float dp = (open_ ? 0.15 : 0.055) + 0.06 * (vnoise(vec2(tq.x * 3.2, 4.0)) - 0.4) + (open_ ? 0.055 * max(sin(tq.x * 17.0 + 3.0 * vnoise(vec2(tq.x * 2.0, 1.0))), 0.0) : 0.0);
			float d = 0.5 - p.y - dp; vec3 s = snow * (0.80 + 0.22 * smoothstep(dp, 0.0, 0.5 - p.y)) ; s = mix(s, vec3(0.55, 0.66, 0.90), smoothstep(0.045, 0.0, -d) * 0.55);
			s += vec3(0.7) * step(0.975, ihash(floor(tq * 40.0) + floor(clock * 3.0 + ihash(floor(tq * 40.0)) * 7.0)));
			c = mix(c * (1.0 - 0.35 * smoothstep(0.05, 0.0, d)), s, smoothstep(px * 0.6, -px * 0.6, d));
		}
	}
	c *= 1.0 + 0.08 * piece;
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) {
		float g = fbm(tq * 3.0 + vec2(0.0, -clock * 2.4)) + max(a.x, a.y) * 0.6;
		c = mix(c, mix(vec3(1.0, 0.24, 0.08), vec3(1.0, 0.84, 0.40), smoothstep(0.55, 0.9, g)) * (1.05 + 0.3 * sin(clock * 14.0)), ar * smoothstep(0.42, 0.60, g));
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = c, emi = vec3(0.0);
	block_end(alb, emi, flake > 0.5 ? vec3(0.0) : op, on);
	ALBEDO = alb + emi;
}
