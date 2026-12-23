// A carved face, one of seven, and seven bands of carving: how high the wood stands there (0 cut deep, 1 proud), and what is painted on it:
// 0 the wood, 1 bone white, 2 a hole one looks into. p -0.5..0.5.
float vm_box(vec2 p, vec2 b) { vec2 q = abs(p) - b; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0); }

vec2 face_carved(vec2 p, int k) {
	float x = abs(p.x), h = 0.55, paint = 0.0;
	// cheeks and brow
	float by = k == 0 ? 0.245 - 0.30 * abs(x - 0.20) : k == 1 ? 0.12 + 0.42 * x : k == 2 ? 0.225 : k == 3 ? 0.265 - 0.9 * (x - 0.20) * (x - 0.20) * 2.0 : k == 4 ? 0.30 - 0.55 * x : k == 5 ? 0.15 + 0.32 * abs(fract(x * 4.0) - 0.5) + 0.06 : 0.10 + 0.55 * x;
	h += 0.38 * smoothstep(0.060, 0.030, abs(p.y - by)) * step(x, 0.41);
	h -= 0.25 * smoothstep(0.03, 0.0, abs(p.y - by - 0.085)) * step(x, 0.41);
	// eyes
	vec2 e = vec2(x - 0.215, p.y - 0.055);
	float r = k == 0 ? length(e) : k == 1 ? length(mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * e * vec2(0.80, 1.55)) : k == 2 ? max(abs(e.x), abs(e.y)) * 1.12 : k == 3 ? length(e) * 0.80 : k == 4 ? length(e * vec2(0.85, 1.0)) + 0.5 * max(e.y + 0.005, 0.0) : k == 5 ? (abs(e.x) + abs(e.y)) * 0.86 : length(e * vec2(0.72, 1.9));
	h = mix(h, 0.30, smoothstep(0.150, 0.125, r));
	h += 0.42 * smoothstep(0.028, 0.010, abs(r - 0.125));
	h += 0.30 * smoothstep(0.100, 0.06, r);
	if (r < 0.098) paint = 1.0;
	if (r < (k == 3 ? 0.060 : 0.050)) { paint = 2.0; h = 0.15; }
	// the nose
	float nw = mix(0.040, k == 2 || k == 4 ? 0.135 : 0.100, smoothstep(0.20, -0.09, p.y));
	float nz = smoothstep(nw + 0.015, nw - 0.03, x) * smoothstep(-0.115, -0.085, p.y) * smoothstep(0.30, 0.20, p.y);
	h = mix(h, 0.75 + 0.35 * smoothstep(nw, 0.0, x), nz);
	if (nz > 0.5) paint = 0.0;
	if (length((vec2(x, p.y) - vec2(0.052, -0.078)) * vec2(1.0, 1.5)) < 0.024) { paint = 2.0; h = 0.2; }
	// the mouth
	vec2 m = p - vec2(0.0, -0.265);
	float d;
	if (k == 0) d = vm_box(m, vec2(0.33, 0.075));
	else if (k == 1) d = vm_box(m + vec2(0.0, 0.9 * x * x - 0.02), vec2(0.30, 0.062));
	else if (k == 2) d = length(m * vec2(0.95, 1.25)) - 0.125;
	else if (k == 3) d = vm_box(m - vec2(0.0, 0.9 * x * x - 0.05), vec2(0.31, 0.070));
	else if (k == 4) d = vm_box(m, vec2(0.25, 0.095)) ;
	else if (k == 5) d = vm_box(m, vec2(0.36, 0.085));
	else d = length(vec2(max(x - 0.17, 0.0), m.y)) - 0.095;
	h += 0.36 * smoothstep(0.040, 0.015, abs(d - 0.022));
	if (d < 0.0) {
		h = 0.12;
		paint = 2.0;
		bool tooth = false;
		if (k == 0) tooth = abs(m.y) > 0.010 && abs(fract(p.x * 7.5 + 0.5) - 0.5) < 0.40;
		else if (k == 1) tooth = abs(fract(p.x * 6.0) - 0.5) < 0.38 && m.y + 0.9 * x * x > -0.035;
		else if (k == 3) tooth = m.y - 0.9 * x * x > -0.10 + abs(fract(p.x * 5.0) - 0.5) * 0.17;
		else if (k == 4) tooth = m.y > 0.045 && abs(fract(p.x * 8.0) - 0.5) < 0.42;
		else if (k == 5) tooth = abs(m.y) > abs(abs(fract(p.x * 6.0) - 0.5) - 0.25) * 0.36 + 0.004 && (m.y > 0.0 || fract(p.x * 6.0 + 0.25) > 0.0);
		else if (k == 6) tooth = abs(x - 0.155) < 0.045 * (1.0 - smoothstep(0.0, 0.10, abs(m.y - 0.09))) + 0.004;
		if (tooth) { paint = 1.0; h = 0.66; }
		if (k == 4 && length((p - vec2(0.0, -0.37)) * vec2(1.0, 0.75)) < 0.115) { paint = 0.0; h = 0.85 - 0.3 * step(x, 0.012); }       // its tongue
	}
	// lines cut in its cheeks
	if (p.y < 0.0 && p.y > -0.19 && x > 0.33) h -= 0.30 * step(abs(fract(p.y * 13.0 + x * 3.0) - 0.5), 0.22);
	return vec2(h, paint);
}

// the bands: v runs along the log, w across it (-0.5..0.5)
vec2 band_carved(float v, float w, int k) {
	float h = 0.55, paint = 0.0;
	float a = abs(w);
	if (k == 0) {                                                  // zigzags
		float z = abs(fract(v * 3.0 + abs(fract(w * 3.0) - 0.5) * 0.9) - 0.5);
		h += 0.40 * smoothstep(0.26, 0.20, z) - 0.25 * smoothstep(0.42, 0.48, z);
		if (z < 0.07) paint = 1.0;
	} else if (k == 1) {                                           // waves that curl over
		vec2 g = vec2(w * 3.0 + 0.5 * mod(floor(v * 3.0), 2.0), v * 3.0);
		vec2 e = fract(g) - 0.5;
		float r = length(e + vec2(0.0, 0.12)), sp = abs(fract(r * 3.2 - atan(e.y + 0.12, e.x) / 6.2832) - 0.5);
		h += 0.45 * smoothstep(0.30, 0.16, sp) * step(r, 0.50) - 0.2;
		if (r < 0.085) paint = 1.0;
	} else if (k == 2) {                                           // suns
		vec2 e = vec2(fract(v) - 0.5, w);
		float r = length(e), an = atan(e.y, e.x) / 6.2832;
		float ray = abs(fract(an * 14.0) - 0.5);
		h += 0.40 * smoothstep(0.02, 0.0, r - 0.15) + 0.36 * step(0.20, r) * smoothstep(0.30, 0.22, ray + r * 0.30);
		h -= 0.30 * smoothstep(0.025, 0.01, abs(r - 0.175));
		if (r < 0.085) paint = 1.0;
	} else if (k == 3) {                                           // a turtle's back
		vec2 g = vec2(w * 2.6, v * 2.6 * 1.1547);
		vec2 i = floor(g), f = fract(g) - 0.5;
		float od = mod(i.y, 2.0);
		vec2 q = abs(vec2(fract(g.x + 0.5 * od) - 0.5, f.y));
		float hx = max(q.x, q.y * 0.866 + q.x * 0.5);
		h += 0.42 * smoothstep(0.44, 0.36, hx) - 0.30 * smoothstep(0.24, 0.20, hx) + 0.35 * smoothstep(0.15, 0.10, hx);
		if (hx < 0.10) paint = 1.0;
	} else if (k == 4) {                                           // one great scroll a block
		vec2 e = vec2(fract(v) - 0.5, w);
		float r = length(e), sp = abs(fract(r * 5.5 + atan(e.y, e.x) / 6.2832) - 0.5);
		h += 0.44 * smoothstep(0.30, 0.18, sp) * step(r, 0.44) - 0.15;
		if (r < 0.065) paint = 1.0;
	} else if (k == 5) {                                           // a palm's leaf: ribs off a spine
		float z = abs(fract(v * 5.0 - a * 2.6) - 0.5);
		h += 0.42 * smoothstep(0.30, 0.16, z) * smoothstep(0.03, 0.06, a) * step(a, 0.42);
		h += 0.45 * smoothstep(0.04, 0.02, a);
		if (a < 0.022) paint = 1.0;
	} else {                                                       // a shark's teeth, row against row
		float t = v * 2.0, f = fract(t), z = abs(fract(w * 3.5 + 0.5 * step(0.5, f)) - 0.5) * 2.0;
		float y = fract(f * 2.0);
		h += 0.40 * smoothstep(0.03, -0.05, z - (1.0 - y)) - 0.12;
		if (z < 0.86 - y && y > 0.10) paint = 1.0;
	}
	return vec2(h, paint);
}
