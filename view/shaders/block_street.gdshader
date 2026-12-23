shader_type spatial;
render_mode cull_disabled, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a a seed
varying flat float turn;
varying vec3 op;
varying vec3 on;
varying flat float midx;
varying float run_;           // how far down this corner of the paint has run
// Spray paint: whatever touches of a colour is one fat throw-up: a halo sprayed round it, a black line by hand, a fade inside, each of the seven
// filled in its own way, white glints, and it drips. A clear goes over the row with a can: covered from left to right, and that runs down the wall.
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	vec3 mid = MODEL_MATRIX[3].xyz;
	midx = mid.x;
	run_ = 0.0;
	vec3 v = block_weld(VERTEX, op);
	if (UV2.x > 0.5) {
		v.z = 0.30 + 0.05 * float(bk_kind) / 7.0;
		if (op.y < -0.49 && !bk_has(bk.y, 2)) {                 // the lowest strip hangs down over what is below: room for the drips
			float dn = dying > 0.5 ? 0.5 + 2.6 * smoothstep(0.25, 1.0, bk2.y) : 0.52;
			v.y -= dn; op.y -= dn; run_ = 1.0;
			v.z += 0.02;
		}
	} else v = vec3(0.0);                                      // (no plate)
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	bk_light.a = 0.0;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, vec3(0.0, 0.0, 1.0), step(0.9, piece));
}
float star(vec2 p, float r) { float a = atan(p.x, p.y), k = abs(fract(a * 5.0 / 6.2832 + 0.5) * 2.0 - 1.0); return length(p) - r * mix(1.0, 0.42, 1.0 - pow(k, 1.4)); }
void fragment() {
	vec3 col = inst.rgb;
	float px = fwidth(op.x) + fwidth(op.x);
	vec2 tq = op.xy + bk_org.xy, wq = op.xy + vec2(midx, bk_org.y);
	vec3 bq = block_in(vec3(op.x, max(op.y, -0.5), op.z));
	vec2 a = abs(bq.xy);
	const float K = 0.24;
	float e = min(a.x, a.y) > K ? K + length(a - K) : max(a.x, a.y);           // rounder than a block
	float wob = (vnoise(tq * 3.1) - 0.5) * 0.055 + (vnoise(tq * 9.0 + 5.0) - 0.5) * 0.012;
	e += wob;
	bool low = !bk_has(bk.y, 2);
	// what runs down: a few to a block, each its own length
	float dr = 9.0, dl = 0.0;
	if (low) for (int i = 0; i < 2; i++) {
		float h = ihash(vec2(floor(midx * 1.0 + 40.0) + float(i) * 13.0, floor(bk_org.y) + 7.0 * float(bk_kind)));
		if (h < 0.62) {
			float x = -0.22 + 0.42 * float(i) + (h - 0.3) * 0.25, l = 0.52 + 0.44 * fract(h * 17.0), w = 0.055 + 0.030 * fract(h * 7.0);
			float y = clamp(op.y, -l, -0.36);
			float d = length(vec2(op.x - x, op.y - y)) - w * (1.0 + 0.45 * smoothstep(-l + 0.12, -l, op.y));
			dr = min(dr, d);
		}
	}
	float out_ = e - 0.468;                                                     // the line's outer side
	if (op.y < -0.5) out_ = 9.0;
	float shape = min(out_, dr);
	vec3 pale = mix(col, vec3(1.0, 0.98, 0.92), 0.62), dark = col * col * 0.45 + col * 0.06, ink = vec3(0.012, 0.010, 0.022);
	// the fade, from above down
	float up = smoothstep(-0.5, 0.5, bq.y + 0.2 * (vnoise(tq * 2.0) - 0.5));
	float grain = ihash(floor(tq * 46.0)) - 0.5;
	vec3 c = mix(col * 0.80, mix(col, pale, 0.35), smoothstep(0.35, 0.65, up + grain * 0.30));
	if (bk_kind == 0) {                                                        // I: bubbles rising in it
		vec2 q = tq * 2.3; vec2 i = floor(q); float h = ihash(i); float r = 0.12 + 0.24 * h; float d = length(q - i - 0.5 - 0.15 * vec2(sin(h * 40.0), cos(h * 60.0)));
		c = mix(c, pale, smoothstep(px * 2.0, -px * 2.0, abs(d - r) - 0.045)); c = mix(c, vec3(1.0), smoothstep(px * 2.0, -px * 2.0, length(q - i - 0.5 - 0.15 * vec2(sin(h * 40.0), cos(h * 60.0)) - vec2(-0.4, 0.4) * r) - 0.05));
	} else if (bk_kind == 1) {                                                 // O: stars
		vec2 q = tq * 1.5 + 0.5; vec2 i = floor(q); vec2 f = q - i - 0.5; float an = ihash(i) * 1.2 - 0.6; f = vec2(f.x * cos(an) - f.y * sin(an), f.x * sin(an) + f.y * cos(an));
		float d = star(f, 0.40); c = mix(c, ink, smoothstep(px * 1.5, -px * 1.5, d - 0.035)); c = mix(c, vec3(1.0, 0.98, 0.9), smoothstep(px * 1.5, -px * 1.5, d));
	} else if (bk_kind == 2) {                                                 // T: printer's dots, bigger towards the bottom
		vec2 q = vec2(tq.x + tq.y, tq.x - tq.y) * 4.2; float d = length(fract(q) - 0.5) - 0.40 * (1.0 - up) - 0.06;
		c = mix(mix(col, pale, 0.25), vec3(0.85, 0.20, 0.03), smoothstep(px * 4.0, -px * 4.0, d));
	} else if (bk_kind == 3) {                                                 // S: waves
		float w = sin(tq.x * 6.0 + sin(tq.y * 4.0) * 1.2 + tq.y * 9.0);
		c = mix(c, dark, smoothstep(-0.15, 0.15, w) * 0.85); c = mix(c, pale, smoothstep(0.10 + px * 6.0, 0.10, abs(w)));
	} else if (bk_kind == 4) {                                                 // Z: broken glass: flat splinters of three tones
		vec2 q = tq * 2.1; vec2 i = floor(q), f = q - i; float b1 = 9.0, b2 = 9.0, id = 0.0;
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); float h = ihash(i + g); float d = length(g + 0.5 + 0.42 * vec2(sin(h * 50.0), cos(h * 80.0)) - f); if (d < b1) { b2 = b1; b1 = d; id = h; } else b2 = min(b2, d); }
		c = id < 0.33 ? mix(col, pale, 0.30) : (id < 0.66 ? col * 0.72 : dark * 1.5); c = mix(ink, c, smoothstep(0.02, 0.05 + px * 2.0, b2 - b1));
	} else if (bk_kind == 5) {                                                 // J: lightning
		float z = abs(fract(tq.y * 1.4 + 0.25) * 2.0 - 1.0) * 0.55; float d = abs(fract((tq.x + z) * 1.35) - 0.5);
		c = mix(c, dark, smoothstep(0.20 + px * 2.0, 0.20, d)); c = mix(c, vec3(1.0, 1.0, 0.75), smoothstep(0.09 + px * 2.0, 0.09, d));
	} else {                                                                   // L: chequers that dissolve upwards
		vec2 q = floor(tq * 5.0); float ck = mod(q.x + q.y, 2.0);
		c = mix(c, ink, ck * step(up, 0.62 + 0.3 * (ihash(q) - 0.5))); 
	}
	// inside the line: a shade at the lower right, white glints at the upper left
	float in_ = e - 0.385;
	vec2 dirn = a.x > a.y ? vec2(sign(bq.x), 0.0) : vec2(0.0, sign(bq.y));
	if (min(a.x, a.y) > K) dirn = normalize(sign(bq.xy) * (a - K));
	float side = dot(dirn, normalize(vec2(-0.6, 0.8)));
	c = mix(c, dark, smoothstep(0.29, 0.31 + px, e) * smoothstep(0.1, -0.25, side) * 0.85);
	c = mix(c, vec3(1.0), smoothstep(px, -px, abs(e - 0.315) - 0.026) * smoothstep(0.45, 0.70, side) * step(0.38, vnoise(tq * 1.7 + 3.0)));
	// the line itself, thicker below
	float lw = 0.012 * (1.0 - side);
	c = mix(c, ink, smoothstep(-px * 0.7, px * 0.7, in_ + lw));
	if (dr < out_ || out_ > 0.0) { if (dr < 0.0 && op.y < -0.36) c = mix(ink, mix(col * 0.85, vec3(1.0), 0.6 * smoothstep(0.012, 0.0, abs(op.x - floor(op.x * 9.0) / 9.0 - 0.05) - 0.01) * 0.0), smoothstep(-0.022, -0.034 - px * 0.4, dr)); }
	// the halo: sprayed, in grains, round it
	float halo = smoothstep(0.075, 0.0, e - 0.455);
	float al = smoothstep(px * 0.5, -px * 0.5, shape);
	if (al < 0.5) {
		if (op.y < -0.5 || ihash(floor(tq * 60.0) + 3.0) > halo * 1.15 || halo < 0.01) { if (dying < 0.5) discard; }
		c = mix(col, vec3(1.0), 0.12) * 0.75;
	}
	if (dying > 0.5) {                                                         // gone over
		float k = bk2.y, wx = midx + op.x, front = -6.2 + 12.6 * clamp(k / 0.42, 0.0, 1.0);
		float past = front - wx + 0.9 * (vnoise(vec2(op.y * 5.0, 3.0 + wx)) - 0.5);
		vec3 over = mix(vec3(0.98, 0.97, 0.95), mix(vec3(1.0, 0.12, 0.45), vec3(0.10, 0.80, 0.95), smoothstep(-5.0, 5.0, wx)), smoothstep(0.2, -0.45, op.y) * 0.75);
		float cov = smoothstep(-0.9, 0.35, past);
		bool wet = ihash(floor(wq * 40.0) + 9.0) < cov * cov;
		float lx = floor(wx * 5.5), h = ihash(vec2(lx, 5.0)), runs = 0.5 + (0.3 + 2.4 * h * h) * smoothstep(0.28, 1.0, k);
		float gone = smoothstep(0.55, 1.0, k);
		float x = abs(fract(wx * 5.5) - 0.5);
		if (op.y < -0.46) {                                                    // the runs
			if (!low || op.y < -runs || x > 0.30 - 0.12 * smoothstep(-0.5, -runs, op.y) || past < 0.5) discard;
			c = over; if (op.y > -runs * gone * 1.02 && gone > 0.0) { if (ihash(floor(wq * 40.0)) < gone * 1.2) discard; }
		} else {
			if (wet) c = over * (0.92 + 0.12 * vnoise(wq * 9.0)); else if (al < 0.5) discard;
			if (ihash(floor(wq * vec2(30.0, 12.0)) + 1.0) < gone * 1.25 - (0.5 + op.y) * -0.35 * gone) discard;
		}
	}
	c *= 1.0 + 0.10 * heat * 0.33 * (0.4 + 0.6 * beat) + 0.10 * piece;
	float ar = armed * step(0.9, piece);
	if (ar > 0.0 && al > 0.5) {
		float g = fbm(tq * 3.0 + vec2(0.0, -clock * 2.4)) + e * 0.5;
		c = mix(c, mix(vec3(1.0, 0.16, 0.06), vec3(1.0, 0.80, 0.25), smoothstep(0.55, 0.9, g)) * (1.05 + 0.3 * sin(clock * 14.0)), ar * smoothstep(0.42, 0.60, g));
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = c, emi = vec3(0.0);
	block_end(alb, emi, vec3(op.x, max(op.y, -0.5) * step(-0.5, op.y), op.z), vec3(0.0, 0.0, 1.0));
	ALBEDO = alb + emi;
}
