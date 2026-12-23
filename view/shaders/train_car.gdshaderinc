// A model railway's rolling stock from the side, in a square: x the way it goes, y up, -0.5..0.5. Gives how far each place stands out; c its
// colour, gl how much it shines, em its own light. k: 0 coach, 1 tank, 2 coal, 3 cattle, 4 circus, 5 a load under canvas, 6 timber; 7 the engine.
float tc_box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }

float car(vec2 p, int k, vec3 col, float roll, float sd, out vec3 c, out float gl, out float em) {
	vec3 steel = vec3(0.34, 0.35, 0.38), dark = vec3(0.020, 0.018, 0.020), brass = vec3(0.92, 0.55, 0.12), cream = vec3(0.92, 0.80, 0.58);
	c = col * (0.15 + 0.07 * smoothstep(0.5, -0.3, p.y));
	gl = 0.0; em = 0.0;
	float h = 0.0;
	// rail and sleepers
	if (p.y < -0.435) {
		if (p.y > -0.468) { c = steel * 1.5; gl = 1.0; return 0.6 + (p.y + 0.45) * 6.0; }
		float s = abs(fract(p.x * 5.0) - 0.5);
		c = s < 0.32 ? vec3(0.13, 0.06, 0.028) : vec3(0.060, 0.052, 0.050);
		return s < 0.32 ? 0.4 : 0.2;
	}
	// underframe
	if (p.y < -0.17 && p.y > -0.262 && abs(p.x) < 0.455) { c = dark * 1.8 + 0.01; h = 0.45; gl = 0.4; if (abs(p.y + 0.188) < 0.014) c = brass * 0.55; }
	float d;
	if (k == 0) {                                                  // a coach, its lamps lit
		d = tc_box(p - vec2(0.0, 0.105), vec2(0.455, 0.30), 0.05);
		if (d < 0.0) {
			c = col; gl = 1.0; h = 0.75 - 0.25 * smoothstep(-0.05, 0.0, d);
			if (p.y > 0.285) { c = mix(cream, dark, 0.82); h = 0.95 - 1.1 * (p.y - 0.285); gl = 0.5; }
			else if (p.y > -0.02 && p.y < 0.255) {
				c = cream; float x = abs(fract(p.x * 3.3 + 0.5) - 0.5) / 3.3;
				vec2 q = vec2(x, p.y - 0.115);
				float w = tc_box(q, vec2(0.105, 0.098), 0.03);
				if (w < 0.0) { h = 0.45; c = vec3(1.0, 0.60, 0.20); em = 0.75 * smoothstep(0.0, -0.03, w); if (abs(q.y - 0.045) < 0.008) { c = col * 0.4; em = 0.0; } }
				else if (w < 0.018) { c = brass * 0.8; h = 0.9; }
			} else if (abs(p.y + 0.105) < 0.010) c = brass;
		}
	} else if (k == 1) {                                           // a tank, riveted, with its dome
		vec2 q = p - vec2(0.0, 0.05);
		d = tc_box(q, vec2(0.455, 0.225), 0.10);
		float dm = tc_box(p - vec2(0.0, 0.31), vec2(0.105, 0.085), 0.05);
		if (dm < 0.0) { c = brass; h = 0.8 * sqrt(max(1.0 - pow(p.x / 0.115, 2.0), 0.0)); gl = 1.0; if (p.y > 0.35) c *= 0.7; }
		if (d < 0.0) {
			c = col; gl = 1.3; h = 1.15 * sqrt(max(1.0 - pow(q.y / 0.235, 2.0), 0.0));
			float x = abs(abs(p.x) - 0.235);
			if (x < 0.022) { c = steel; h += 0.12; }
			vec2 e = p - vec2(0.0, 0.05);
			float r = length(e);
			if (r < 0.105) { c = cream; if (r > 0.080 || tc_box(e, vec2(0.050, 0.013), 0.0) < 0.0 || tc_box(e, vec2(0.013, 0.050), 0.0) < 0.0) c = col * 0.6; }
			if (abs(q.y + 0.10) < 0.007) c *= 0.55;
		}
		if (abs(abs(p.x) - 0.36) < 0.010 && p.y > -0.17 && p.y < 0.30) { c = steel; h = 1.2; }
	} else if (k == 2) {                                           // coal
		float top = 0.27 + 0.10 * sin((p.x + 0.5) * 3.1416) + 0.05 * (vnoise(vec2(p.x * 13.0 + sd, sd)) - 0.5);
		if (p.y < top && p.y > 0.10 && abs(p.x) < 0.43) {
			vec2 g = p * 11.0 + sd; vec2 i = floor(g + 0.35 * sin(g.yx * 2.0));
			float f = ihash(i);
			c = vec3(0.014, 0.014, 0.018) + 0.07 * step(0.72, f) * vec3(0.8, 0.9, 1.1); h = 0.35 + 0.6 * f; gl = 1.4;
		}
		float slope = 0.455 - 0.75 * max(-0.02 - p.y, 0.0);
		if (p.y < 0.175 && p.y > -0.19 && abs(p.x) < slope) {
			c = col; gl = 0.8; h = 0.7;
			float x = abs(fract(p.x * 4.4 + 0.5) - 0.5) / 4.4;
			if (x < 0.026) { h = 1.05; c = col * 1.12; }
			if (p.y > 0.13) { h = 1.15; c = col * 1.15; }
			c = mix(c, vec3(0.20, 0.08, 0.03), 0.45 * smoothstep(0.62, 0.8, vnoise(p * vec2(9.0, 5.0) + sd)));
		}
	} else if (k == 3) {                                           // cattle: slats, and who looks out between them
		d = tc_box(p - vec2(0.0, 0.105), vec2(0.455, 0.29), 0.02);
		if (d < 0.0) {
			float s = abs(fract(p.y * 7.4 + 0.12) - 0.5);
			c = mix(col, col * 0.75, vnoise(vec2(p.x * 5.0, p.y * 40.0))); h = 0.75; gl = 0.4;
			if (p.y > 0.315) { c = mix(steel, col, 0.25) * 0.55; h = 0.95; gl = 0.7; }
			else if (s > 0.30 && abs(p.x) < 0.40 && p.y > -0.10 && p.y < 0.28) { c = vec3(0.012, 0.008, 0.006); h = 0.25; }
			vec2 e = p - vec2(0.0, 0.110);
			float w = tc_box(e, vec2(0.165, 0.118), 0.04);
			if (w < 0.0) {                                            // a hatch, and a cow in it
				h = 0.3; c = vec3(0.02, 0.012, 0.008);
				vec2 q = e + vec2(0.012 * sin(clock * 0.8 + sd), 0.028);
				float hd = tc_box(q * vec2(1.0, 0.9), vec2(0.086, 0.095), 0.06);
				float ear = length((vec2(abs(q.x) - 0.120, q.y - 0.052)) * vec2(1.0, 1.9)) - 0.040;
				if (hd < 0.0 || ear < 0.0) { c = mix(vec3(0.90, 0.85, 0.78), vec3(0.09, 0.05, 0.035), step(0.0, q.x + 0.10 * sin(q.y * 16.0 + sd) - 0.01)); h = 0.75; gl = 0.2; }
				if (length((q + vec2(0.0, 0.062)) * vec2(0.75, 1.3)) < 0.052) { c = vec3(0.90, 0.50, 0.46); h = 0.95; if (abs(abs(q.x) - 0.026) < 0.010 && abs(q.y + 0.060) < 0.011) c *= 0.3; }
				float bl = step(0.05, fract(clock * 0.23 + sd * 0.7));
				if (length((vec2(abs(q.x) - 0.045, q.y - 0.030)) * vec2(1.0, 1.0 + 6.0 * (1.0 - bl))) < 0.016) { c = vec3(0.01); gl = 2.0; }
			} else if (w < 0.024) { c = col * 0.55; h = 1.0; }
		}
	} else if (k == 4) {                                           // the circus: gold bars, and two eyes behind them
		d = tc_box(p - vec2(0.0, 0.105), vec2(0.455, 0.30), 0.03);
		if (d < 0.0) {
			c = col; gl = 0.9; h = 0.8;
			vec2 e = p - vec2(0.0, 0.055);
			float w = max(tc_box(e, vec2(0.345, 0.185), 0.07), e.y - 0.165 + 0.35 * e.x * e.x);
			if (w < 0.0) {
				c = vec3(0.012, 0.005, 0.018); h = 0.2; gl = 0.0;
				vec2 q = vec2(abs(e.x - 0.09 * sin(clock * 0.45 + sd)) - 0.062, e.y - 0.035);
				float ey = length(q * vec2(1.0, 1.5)) - 0.034;
				if (ey < 0.0 && fract(clock * 0.19 + sd) > 0.04) { c = vec3(0.95, 0.80, 0.12); em = 0.9; if (abs(q.x) < 0.010) { c = vec3(0.0); em = 0.0; } }
				float b = abs(fract(e.x * 7.6 + 0.5) - 0.5) / 7.6;
				if (b < 0.017) { c = brass; em = 0.0; h = 0.75 + 0.3 * (1.0 - b / 0.017); gl = 1.3; }
			} else if (w < 0.030) { c = brass; h = 1.05; gl = 1.3; }
			if (p.y > 0.27) {                                          // a scalloped board along the top
				float x = abs(fract(p.x * 4.4) - 0.5) / 4.4;
				float sc = p.y - 0.300 + 2.2 * x * x * 4.0;
				if (sc > 0.0) { c = cream; h = 1.1; if (length(vec2(x, p.y - 0.355)) < 0.026) c = col * 0.9; }
			}
		}
	} else if (k == 5) {                                           // a load under canvas, roped down
		float top = 0.33 + 0.055 * sin(p.x * 7.0 + sd) - 0.55 * pow(max(abs(p.x) - 0.24, 0.0), 1.4) * 2.0;
		if (p.y < top && p.y > -0.18 && abs(p.x) < 0.452) {
			float f = vnoise(vec2(p.x * 9.0 + 1.5 * p.y + sd, p.y * 2.2)) * 0.6 + 0.4 * vnoise(vec2(p.x * 21.0 - 3.0 * p.y, p.y * 4.0 + sd));
			c = col * (0.68 + 0.62 * f); h = 0.55 + 0.55 * f + 0.4 * smoothstep(0.0, 0.10, top - p.y); gl = 0.25;
			float x = abs(abs(fract(p.x * 2.15 + p.y * 1.5) - 0.5) - abs(fract(p.x * 2.15 - p.y * 1.5) - 0.5));
			float r1 = abs(fract(p.x * 2.15 + p.y * 1.6) - 0.5), r2 = abs(fract(p.x * 2.15 - p.y * 1.6 + 0.5) - 0.5);
			if (min(r1, r2) < 0.034) { c = vec3(0.78, 0.60, 0.34); h += 0.35; }
			if (p.y < -0.12) { c = vec3(0.30, 0.15, 0.06); h = 0.9; }
		}
	} else if (k == 6) {                                           // timber: trunks, chained between stakes
		float top = 0.36 - 0.13 * step(0.33, abs(p.x)) * step(0.0, 1.0);
		if (p.y < top && p.y > -0.175 && abs(p.x) < 0.455) {
			float n = 3.35, y = (p.y + 0.175) * n / 0.535 * 1.0, i = floor(y), f = fract(y) - 0.5;
			float b = vnoise(vec2(p.x * 3.5 + i * 9.0 + sd, p.y * 44.0));
			c = col * mix(vec3(0.50, 0.38, 0.30), vec3(1.02, 0.96, 0.88), b); h = 1.05 * sqrt(max(1.0 - f * f * 3.9, 0.0)); gl = 0.25;
			vec2 e = vec2((p.x - 0.18 * sin(i * 4.0 + sd)) * 5.0, f * 1.5);
			if (length(e) < 0.30) c *= 0.55 + 0.4 * abs(fract(length(e) * 7.0) - 0.5);
			if (abs(p.x) > 0.415) { c = vec3(0.95, 0.68, 0.36) * (0.72 + 0.35 * step(0.5, fract(abs(f) * 6.0))); }
			float cy = abs(abs(p.x) - 0.235);
			if (cy < 0.028) { c = dark * 3.0 + 0.02; h = 1.3; gl = 0.8; }
		}
	} else {                                                       // the engine
		// steam that rolls back off the funnel
		vec2 s = p - vec2(0.10, 0.36);
		float T = clock * 1.1 + heat_t * 0.5 + sd;
		float sm = vnoise(vec2(p.x * 7.0 + T * 3.0, p.y * 7.0 + sd)) * 0.65 + 0.35 * vnoise(vec2(p.x * 15.0 + T * 4.5, p.y * 14.0));
		float dn = smoothstep(0.44, 0.62, sm + 0.22 * smoothstep(0.35, 0.0, abs(s.x)) - 1.1 * abs(p.y - 0.385 - 0.10 * (0.30 - p.x) * 0.3)) * step(p.x, 0.36) * smoothstep(-0.48, -0.3, p.x);
		c = mix(c, mix(vec3(0.42, 0.44, 0.50), vec3(0.90), sm), dn * 0.75); h = 0.35 * dn;
		d = tc_box(p - vec2(0.13, 0.025), vec2(0.275, 0.170), 0.03);
		if (d < 0.0) {
			c = col; gl = 1.4; h = 0.95 * sqrt(max(1.0 - pow((p.y - 0.025) / 0.18, 2.0), 0.0));
			if (p.x > 0.265) { c = dark + 0.012; gl = 0.7; }
			if (min(abs(p.x - 0.262), abs(p.x - 0.065)) < 0.011) { c = brass; h += 0.1; }
		}
		if (tc_box(p - vec2(0.425, 0.020), vec2(0.020, 0.125), 0.02) < 0.0) { c = steel * 0.6; h = 0.5; gl = 0.8; }
		float w = 0.050 + 0.030 * smoothstep(0.30, 0.40, p.y);                // funnel
		if (abs(p.x - 0.330) < w && p.y > 0.18 && p.y < 0.425) { c = p.y > 0.385 ? brass : dark + 0.015; h = 0.8 * sqrt(max(1.0 - pow((p.x - 0.33) / w, 2.0), 0.0)) + 0.1; gl = 1.0; }
		if (length((p - vec2(0.155, 0.205)) * vec2(1.0, 0.85)) < 0.074 && p.y > 0.17) { c = brass; h = 0.9 * sqrt(max(1.0 - pow((p.x - 0.155) / 0.075, 2.0), 0.0)); gl = 1.5; }
		d = tc_box(p - vec2(-0.285, 0.065), vec2(0.165, 0.265), 0.02);
		if (d < 0.0) {
			c = col; h = 0.85; gl = 1.0;
			if (abs(d + 0.030) < 0.007) c = brass;
			float q = tc_box(p - vec2(-0.285, 0.170), vec2(0.088, 0.080), 0.03);
			if (q < 0.0) { h = 0.4; c = vec3(1.0, 0.50, 0.13); em = 0.95; } else if (q < 0.016) { c = brass; h = 1.0; }
		}
		if (tc_box(p - vec2(-0.285, 0.345), vec2(0.205, 0.026), 0.02) < 0.0) { c = dark + 0.02; h = 1.0; gl = 0.8; }
		if (p.x > 0.405 && p.x < 0.465 && abs(p.y + 0.205) < 0.045) { c = vec3(0.85, 0.05, 0.03); h = 1.0; }
		float l = length(p - vec2(0.425, 0.160));
		if (l < 0.046) { c = vec3(1.0, 0.88, 0.55); em = 1.1; h = 1.0; }
	}
	// wheels last: they turn
	bool eng = k == 7;
	float n = eng ? 3.0 : 2.0, wx = eng ? clamp(floor((p.x + 0.375) / 0.25), 0.0, 2.0) * 0.25 - 0.25 : (p.x < 0.0 ? -0.255 : 0.255);
	float R = eng ? 0.120 : 0.108;
	vec2 q = p - vec2(wx, -0.435 + R);
	float r = length(q);
	if (r < R) {
		vec2 u = mat2(vec2(cos(roll), -sin(roll)), vec2(sin(roll), cos(roll))) * q;
		float an = atan(u.y, u.x) / 6.2832;
		bool rim = r > R - 0.026;
		c = rim ? steel * 1.5 : dark; gl = rim ? 1.0 : 0.2; h = rim ? 1.0 : 0.3; em = 0.0;
		if (!rim && (abs(fract(an * 6.0) - 0.5) < 0.05 / max(r, 0.02) * 0.17 || r < 0.030)) { c = eng ? vec3(0.80, 0.06, 0.03) : mix(col, steel, 0.4); h = 0.75; gl = 0.6; }
	}
	if (eng) {                                                     // the rod that drives them
		vec2 o = vec2(cos(roll), -sin(roll)) * 0.055;
		vec2 e = p - vec2(0.0, -0.435 + R) - o;
		if (abs(e.y) < 0.017 && abs(e.x) < 0.275) { c = steel * 1.9; h = 1.3; gl = 1.4; em = 0.0; }
	}
	return h;
}
