// Vehicles seen from above. q: x along (the front is +x), y across, to its left; lim: how far it goes, x to the back, y to the front; k what
// it is: 0 a bendy bus, 1 a camper as wide as a lane and a half, 2 a taxi, 3 a van, 4 an open car with a dog in it, 5 a farmer's lorry, 6 a
// breakdown lorry with a little one on its back, 7 a small car. Gives how high it stands there (0: the road); c its colour, e its own light,
// gl how it shines. sig: x blink of the left side, y of the right, z brakes, w headlamps.
float tv_box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float tv_up(float d, float s) { return smoothstep(0.0, s, -d); }          // rises from its edge inwards
const vec3 TV_CREAM = vec3(0.90, 0.84, 0.72);

// a windscreen or window, dark, the sky in it
void tv_glass(vec2 q, float on_, inout vec3 c, inout float gl) {
	float g = fract((q.x * 0.5 + q.y) * 1.6 + 0.2);
	vec3 a = mix(vec3(0.018, 0.040, 0.075), vec3(0.10, 0.22, 0.34), smoothstep(0.42, 0.50, g) * smoothstep(0.68, 0.60, g));
	c = mix(c, a, on_);
	gl = mix(gl, 1.4, on_);
}
// a small car round q's middle: what a taxi, the small ones and the one on the lorry are made of
float tv_small(vec2 q, float L, float W, vec3 col, float px, inout vec3 c, inout float gl) {
	float d = tv_box(q, vec2(L, W), W * 0.42);
	if (d > 0.0) return 0.0;
	float s = L / 0.455;
	float h = 0.17 * tv_up(d, 0.055 * s);
	c = col; gl = 1.0;
	c *= 1.0 - 0.35 * smoothstep(px, 0.0, abs(q.x - 0.215 * s) - 0.004 * s);      // the bonnet's edge
	vec2 r = q - vec2(-0.055 * s, 0.0);
	float g = tv_box(r, vec2(0.265 * s, W * 0.86), 0.085 * s), t = tv_box(r - vec2(-0.02 * s, 0.0), vec2(0.150 * s, W * 0.68), 0.05 * s);
	if (g < 0.0) {
		h = mix(0.17, 0.31, tv_up(g, 0.10 * s));
		float on_ = smoothstep(0.0, px, t) * smoothstep(0.0, -px, g);
		tv_glass(q / s, on_ * step(0.012 * s, abs(abs(r.x + 0.02 * s) - 0.158 * s) + step(abs(q.y), W * 0.62)), c, gl);
	}
	return h;
}
float vehicle(vec2 q, vec2 lim, int k, vec3 col, float sd, vec4 sig, float px, out vec3 c, out vec3 e, out float gl) {
	c = col; e = vec3(0.0); gl = 0.9;
	float mid = (lim.x + lim.y) * 0.5, L = (lim.y - lim.x) * 0.5;
	float x = q.x - mid, W = 0.425;
	vec2 p = vec2(x, q.y);
	vec3 dark = col * 0.16 + 0.004, pale = mix(col, TV_CREAM, 0.62);
	float h = 0.0, d;
	float f = lim.y - q.x, r = q.x - lim.x;                               // from its front, from its back
	if (k == 1) {                                                          // the camper: 2 x 2, its front up
		W = 0.90;
		d = tv_box(p, vec2(L, W), 0.16);
		if (d > 0.0) return 0.0;
		float live = tv_box(q - vec2(-0.20, 0.0), vec2(0.70, W - 0.01), 0.11);     // where one lives
		h = 0.19 * tv_up(d, 0.07);
		if (live < 0.0) h = mix(h, 0.38, tv_up(live, 0.09));
		c *= 1.0 - 0.45 * smoothstep(0.030, 0.0, abs(live));
		float ws = tv_box(q - vec2(0.625, 0.0), vec2(0.085, 0.72), 0.06);
		tv_glass(q, smoothstep(px, -px, ws), c, gl);
		if (live < -0.05) {
			if (live > -0.085) c = pale;                                          // a pale line round its roof
			for (int i = 0; i < 2; i++) {                                         // two boards for the waves
				float y = 0.50 + 0.21 * float(i);
				vec2 b = q - vec2(-0.20, y);
				float w = 0.086 * pow(max(1.0 - pow(abs(b.x - 0.03) / 0.57, 2.6), 0.0), 0.6);
				float bd = abs(b.y) - w;
				if (bd < 0.0) { c = i == 0 ? vec3(1.0, 0.86, 0.55) : vec3(1.0, 0.42, 0.26); h = 0.43 + 0.03 * tv_up(bd, 0.05); if (abs(b.y) < 0.012 || abs(b.x + 0.26) < 0.030) c = i == 0 ? vec3(0.95, 0.30, 0.20) : TV_CREAM; gl = 1.2; }
				else if (bd < 0.030) c *= 0.55;
			}
			float hat = tv_box(q - vec2(0.12, -0.12), vec2(0.17, 0.25), 0.05);      // a hatch, light in it
			if (hat < 0.0) { c = mix(vec3(0.62, 0.72, 0.76), col, 0.2); h = 0.42; gl = 1.3; e = vec3(1.0, 0.62, 0.22) * 0.55 * sig.w; if (hat > -0.03) { c = pale; e = vec3(0.0); } }
			vec2 so = q - vec2(-0.52, -0.16);                                     // the sun's plate
			float sp = tv_box(so, vec2(0.23, 0.30), 0.02);
			if (sp < 0.0) { vec2 g = abs(fract(so * vec2(7.0, 6.0)) - 0.5); c = mix(vec3(0.020, 0.045, 0.15), vec3(0.20, 0.32, 0.52), max(smoothstep(0.42, 0.46, max(g.x, g.y)), 0.0) * 0.6); h = 0.41; gl = 1.4; }
			vec2 fa = q - vec2(0.11, -0.63);                                      // a fan that turns
			float fr = length(fa);
			if (fr < 0.125) { float a = atan(fa.y, fa.x) + clock * 2.4 + heat_t; c = fr > 0.105 ? pale : mix(dark, vec3(0.55), step(0.0, sin(a * 3.0)) * step(0.02, fr)); h = 0.41; }
		}
		W = 0.86;
	} else if (k == 0) {                                                   // the bus: roof hatches, a bellows in its middle
		d = tv_box(p, vec2(L, 0.435), 0.10);
		if (d > 0.0) return 0.0;
		h = 0.36 * tv_up(d, 0.075);
		float be = abs(q.x) - 0.155;
		float wn = abs(abs(q.y) - 0.385);
		if (wn < 0.022 && f > 0.20 && r > 0.10 && abs(fract(q.x * 3.0) - 0.5) < 0.40) { tv_glass(q, 1.0, c, gl); e = vec3(1.0, 0.66, 0.26) * 0.7 * sig.w; }
		if (abs(q.y) < 0.27) c = mix(c, pale, smoothstep(px, -px, abs(abs(q.y) - 0.225) - 0.014));
		float s = q.x - floor(q.x) - 0.5;
		float ht = tv_box(vec2(s, q.y), vec2(0.15, 0.125), 0.04);
		if (ht < 0.0 && be > 0.1) { c = ht > -0.022 ? col * 0.55 : mix(col, vec3(1.0), 0.28); h = 0.40; }
		if (be < 0.0) { float w = abs(fract(q.x * 9.7) - 0.5) * 2.0; c = mix(col * 0.12, col * 0.42, w); h = (0.27 + 0.06 * w) * tv_up(d, 0.06); gl = 0.2; e = vec3(0.0); }
		if (f < 0.155 && f > 0.055 && abs(q.y) < 0.34) tv_glass(q, 1.0, c, gl);
		W = 0.41;
	} else if (k == 3) {                                                   // the van: a long roof with a rack, a ladder and what went on top
		d = tv_box(p, vec2(L, W), 0.11);
		if (d > 0.0) return 0.0;
		h = 0.18 * tv_up(d, 0.06);
		float b = tv_box(q - vec2(-0.17, 0.0), vec2(0.735, W - 0.02), 0.07);
		if (b < 0.0) h = mix(h, 0.36, tv_up(b, 0.09));
		float ws = tv_box(q - vec2(0.585, 0.0), vec2(0.075, 0.335), 0.05);
		tv_glass(q, smoothstep(px, -px, ws), c, gl);
		vec2 lq = q - vec2(-0.20, 0.17);
		if (b < -0.05) {
			float rib = abs(fract(q.x * 5.0) - 0.5);
			c *= 0.90 + 0.14 * smoothstep(0.18, 0.30, rib);
			if (abs(lq.x) < 0.56 && abs(lq.y) < 0.115) {
				float rung = abs(fract(lq.x * 7.0) - 0.5) / 7.0;
				if (abs(abs(lq.y) - 0.093) < 0.020 || rung < 0.014) { c = mix(TV_CREAM, col, 0.18); h = 0.42; } else c *= 0.72;
			}
			vec2 bx = q - vec2(-0.48, -0.17), by = q - vec2(-0.05, -0.19);
			float b1 = tv_box(bx, vec2(0.20, 0.13), 0.02), b2 = tv_box(by, vec2(0.15, 0.10), 0.02);
			if (b1 < 0.0) { c = vec3(0.56, 0.34, 0.15); h = 0.46; if (abs(bx.y) < 0.022) c = vec3(0.80, 0.66, 0.42); }
			if (b2 < 0.0) { c = mix(col, vec3(1.0), 0.45); h = 0.44; if (min(abs(by.x), abs(by.y)) < 0.018) c = vec3(0.95, 0.30, 0.24); }
		}
	} else if (k == 4) {                                                   // the open car, and who drives it
		float rr = 0.20;
		d = tv_box(p, vec2(L, W * (0.95 + 0.05 * cos(q.x * 3.0))), rr);
		if (d > 0.0) return 0.0;
		h = 0.21 * tv_up(d, 0.10);
		c = mix(c, pale, smoothstep(px, -px, abs(abs(q.y) - 0.055) - 0.024) * step(0.22, abs(q.x + 0.14)));       // two stripes over it all
		float ck = tv_box(q - vec2(-0.16, 0.0), vec2(0.36, 0.315), 0.13);
		if (ck < 0.0) {
			h = mix(0.21, 0.08, tv_up(ck, 0.04));
			c = col * 0.22; gl = 0.2;
			for (int i = 0; i < 2; i++) {
				vec2 st = q - vec2(-0.24, i == 0 ? 0.155 : -0.155);
				float s1 = tv_box(st, vec2(0.13, 0.125), 0.05);
				if (s1 < 0.0) { c = mix(TV_CREAM, col, 0.12) * (0.82 + 0.18 * step(0.5, fract(st.x * 13.0))); h = 0.13; if (st.x < -0.07) { h = 0.21; c *= 1.1; } }
			}
			vec2 wh = q - vec2(0.03, 0.155);
			if (abs(length(wh * vec2(1.4, 1.0)) - 0.090) < 0.014) { c = vec3(0.10, 0.05, 0.03); h = 0.20; }
			vec2 dg = q - vec2(-0.20 + 0.012 * sin(clock * 2.1 + sd), 0.155);                // the dog, its ears in the wind
			float hd = length(dg * vec2(0.92, 1.0)) - 0.088, nz = length((dg - vec2(0.090, 0.0)) * vec2(0.9, 1.15)) - 0.050;
			float fl = 0.028 * sin(clock * 9.0 + sd) * (0.4 + 0.3 * heat);
			vec2 ea = vec2(dg.x + 0.050 + 0.35 * max(abs(dg.y) - 0.07, 0.0), abs(dg.y) - 0.105 - fl * 0.5);
			float er = length(ea * vec2(0.62, 1.25)) - 0.052;
			if (min(hd, nz) < 0.0) { c = vec3(0.78, 0.50, 0.25); h = 0.34; gl = 0.1; if (nz < 0.0) c = vec3(0.95, 0.84, 0.66); if (length(dg - vec2(0.128, 0.0)) < 0.021) c = vec3(0.02); if (length(vec2(dg.x - 0.040, abs(dg.y) - 0.042)) < 0.015) c = vec3(0.015); }
			if (er < 0.0) { c = vec3(0.36, 0.17, 0.07); h = 0.36; gl = 0.1; }
		}
		float ws = abs(q.x - 0.235 + 0.35 * q.y * q.y) - 0.030;
		if (ws < 0.0 && abs(q.y) < 0.33) { tv_glass(q, 0.9, c, gl); h = 0.27; }
	} else if (k == 5) {                                                   // the farmer's: a load of cabbages between boards
		float cab = tv_box(q - vec2(0.655, 0.0), vec2(0.285, W - 0.01), 0.11), bed = tv_box(q - vec2(-0.305, 0.0), vec2(0.635, W), 0.04);
		d = min(cab, bed);
		if (d > 0.0) return 0.0;
		if (cab < 0.0) {
			h = 0.31 * tv_up(cab, 0.09);
			tv_glass(q, smoothstep(px, -px, tv_box(q - vec2(0.775, 0.0), vec2(0.060, 0.33), 0.04)), c, gl);
			if (tv_box(q - vec2(0.56, 0.0), vec2(0.11, 0.25), 0.05) < 0.0) c = mix(col, vec3(1.0), 0.22);
		} else {
			h = 0.24 * tv_up(bed, 0.03);
			c = mix(col * 0.75, vec3(0.42, 0.25, 0.10), 0.35) * (0.85 + 0.25 * vnoise(q * vec2(4.0, 40.0)));
			if (bed < -0.055) {
				c = col * 0.16; h = 0.10; gl = 0.15;
				vec2 g = (q - vec2(-0.305, 0.0)) * vec2(3.45, 4.05);
				g.x += 0.5 * mod(floor(g.y), 2.0);
				vec2 i = floor(g), s = fract(g) - 0.5;
				float n = ihash(i + floor(sd * 3.0)), l = length(s);
				if (l < 0.49 && abs(q.x + 0.305) < 0.60) {
					float a = atan(s.y, s.x), lf = 0.5 + 0.5 * cos(a * 5.0 + l * 9.0 + n * 20.0);
					h = 0.13 + 0.20 * sqrt(max(1.0 - l * l * 4.0, 0.0));
					c = mix(col * vec3(0.62, 0.72, 0.55), mix(col, vec3(0.93, 1.0, 0.72), 0.62), clamp(1.15 - l * 2.1 + 0.30 * lf - 0.15, 0.0, 1.0)) * (0.9 + 0.2 * n);
				}
			}
		}
	} else if (k == 6) {                                                   // the breakdown lorry
		float cab = tv_box(q - vec2(0.655, 0.0), vec2(0.285, W), 0.09), bed = tv_box(q - vec2(-0.305, 0.0), vec2(0.635, W), 0.03);
		d = min(cab, bed);
		if (d > 0.0) return 0.0;
		if (cab < 0.0) {
			h = 0.33 * tv_up(cab, 0.08);
			tv_glass(q, smoothstep(px, -px, tv_box(q - vec2(0.780, 0.0), vec2(0.060, 0.34), 0.04)), c, gl);
			vec2 bc = q - vec2(0.54, 0.0);                                        // lamps that go round
			if (tv_box(bc, vec2(0.055, 0.285), 0.04) < 0.0) {
				h = 0.39; c = vec3(0.30, 0.14, 0.03);
				float a = sin(clock * 5.2 + (bc.y > 0.0 ? 0.0 : 2.4));
				if (abs(bc.y) > 0.075) { c = vec3(1.0, 0.50, 0.06); e = vec3(1.0, 0.48, 0.04) * (0.25 + 1.0 * smoothstep(0.2, 1.0, a)); }
			}
		} else {
			h = 0.20 * tv_up(bed, 0.03);
			float bar = abs(q.y) - 0.355;
			c = mix(col * 0.62, col * 0.42, step(0.5, fract(q.x * 6.0)) * step(bar, 0.0));
			if (bar > 0.0) c = col;
			if (r < 0.075) c = mix(vec3(0.95, 0.90, 0.82), vec3(0.75, 0.05, 0.03), step(0.5, fract(q.y * 4.0 + q.x * 3.0)));
			vec3 c2 = c; float g2 = gl;
			float hs = tv_small(q - vec2(-0.32, 0.0), 0.43, 0.285, mix(TV_CREAM, col, 0.22), px, c2, g2);
			if (hs > 0.0) { h = 0.20 + hs * 0.85; c = c2; gl = g2; }
			else c *= 0.65 + 0.35 * smoothstep(0.0, 0.10, tv_box(q - vec2(-0.33, -0.02), vec2(0.43, 0.285), 0.12));
		}
	} else {                                                               // a taxi, or one of the small ones
		h = tv_small(q, L, W - 0.015, col, px, c, gl);
		if (h <= 0.0) return 0.0;
		d = tv_box(p, vec2(L, W - 0.015), 0.17);
		if (k == 2) {
			vec2 g = q - vec2(-0.075, 0.0);
			if (abs(g.x) < 0.150 && abs(abs(g.y) - 0.205) < 0.044) c = mix(vec3(0.035), TV_CREAM, step(0.5, fract(floor(g.x * 11.0 + 0.5) * 0.5 + floor((abs(g.y) - 0.205) * 22.7) * 0.5)));
			float s = tv_box(g - vec2(0.02, 0.0), vec2(0.052, 0.115), 0.025);
			if (s < 0.0) { h = 0.40; c = TV_CREAM; e = vec3(1.0, 0.74, 0.28) * (0.25 + 0.65 * sig.w); }
		} else {
			float v = fract(sd * 0.61);
			if (v < 0.5) c = mix(c, pale, smoothstep(px, -px, abs(q.y) - 0.055) * step(0.17, abs(h - 0.05)) * step(gl, 1.1));
			else if (tv_box(q - vec2(-0.075, 0.0), vec2(0.12, 0.16), 0.03) < 0.0) { c = pale; h = 0.35; }
		}
		W = 0.40;
	}
	// lamps in front, red ones behind, the ones that blink at its corners; mirrors
	float ly = abs(q.y) - (W - 0.115);
	float in_f = tv_box(vec2(f - 0.045, ly), vec2(0.040, 0.075), 0.03), in_r = tv_box(vec2(r - 0.032, ly), vec2(0.026, 0.080), 0.02);
	if (in_f < 0.0) { c = vec3(0.95, 0.92, 0.80); e = vec3(1.0, 0.90, 0.62) * (0.35 + 0.85 * sig.w); h = max(h, 0.12); }
	if (in_r < 0.0) { c = vec3(0.55, 0.02, 0.02); e = vec3(1.0, 0.045, 0.02) * (0.28 + 0.30 * sig.w + 0.95 * sig.z); h = max(h, 0.12); }
	float iy = W - 0.030 - abs(q.y);
	float bl = q.y > 0.0 ? sig.x : sig.y;
	if (iy < 0.030 && iy > -0.02 && (abs(f - 0.105) < 0.045 || abs(r - 0.085) < 0.040)) { c = vec3(0.85, 0.34, 0.02); e = vec3(1.0, 0.42, 0.02) * (0.10 + 1.25 * bl); }
	return h;
}
