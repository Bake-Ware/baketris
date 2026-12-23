// Plain old signs, our own hand and our own order (they say nothing). p: -0.5..0.5; under 0 where the sign is.
float eg_seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
float eg_box(vec2 p, vec2 b) { vec2 q = abs(p) - b; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0); }
float eg_sign(int k, vec2 p) {
	if (k == 0) { float r = length(p); return min(abs(r - 0.27) - 0.055, r - 0.09); }                                                     // the sun
	if (k == 1) { float z = 0.055 * (abs(fract(p.x * 4.0) - 0.5) * 4.0 - 1.0); return max(abs(mod(p.y - z + 0.10, 0.20) - 0.10) - 0.038, max(abs(p.x) - 0.40, abs(p.y - z) - 0.27)); }      // water
	if (k == 2) { float w = 0.13 * sin(clamp((p.y + 0.18) / 0.60, 0.0, 1.0) * 3.0); return min(max(abs(p.x + 0.06 * p.y) - w, -p.y - 0.18), eg_seg(p, vec2(0.0, -0.40), vec2(0.0, 0.0)) - 0.030); }   // a reed
	if (k == 3) {                                                                                                                            // a bird that stands
		vec2 q = vec2(p.x * 0.90 + p.y * 0.42, p.y * 0.90 - p.x * 0.42); float d = length((q - vec2(0.02, 0.0)) * vec2(0.55, 1.0)) - 0.165;
		d = min(d, length(p - vec2(-0.20, 0.27)) - 0.11); d = min(d, eg_seg(p, vec2(-0.20, 0.24), vec2(-0.36, 0.20)) - 0.030); d = min(d, eg_seg(p, vec2(-0.16, 0.18), vec2(-0.10, 0.05)) - 0.08);
		return min(d, min(eg_seg(p, vec2(-0.02, -0.10), vec2(-0.04, -0.40)), min(eg_seg(p, vec2(0.09, -0.10), vec2(0.07, -0.40)), eg_seg(p, vec2(-0.14, -0.40), vec2(0.12, -0.40)))) - 0.026);
	}
	if (k == 4) { float d = max(length(p - vec2(0.0, -0.22)) - 0.42, length(p - vec2(0.0, 0.26)) - 0.42); d = min(abs(d) - 0.030, length(p - vec2(0.0, 0.03)) - 0.10); d = min(d, max(abs(length(p - vec2(0.0, -0.32)) - 0.62) - 0.032, max(0.12 - p.y, abs(p.x) - 0.36))); return min(d, eg_seg(p, vec2(0.05, -0.17), vec2(0.02, -0.38)) - 0.030); }     // an eye
	if (k == 5) { float d = abs(p.y + 0.05 - 0.13 * sin(p.x * 13.0)) * 0.62 - 0.040; d = max(d, abs(p.x) - 0.36); return min(d, length((p - vec2(-0.36, 0.20)) * vec2(0.8, 1.2)) - 0.085); }                       // a snake
	if (k == 6) { return min(max(length(p + vec2(0.0, 0.10)) - 0.32, -p.y - 0.10), eg_box(p - vec2(0.0, -0.23), vec2(0.34, 0.045))); }                 // a loaf on its board
	if (k == 7) {                                                                                                                            // a beetle
		vec2 q = vec2(abs(p.x), p.y); float d = length((q - vec2(0.0, -0.06)) * vec2(1.15, 0.92)) - 0.235; d = max(d, -(abs(p.x) - 0.018 + step(0.06, p.y) * 9.0)); d = max(d, -(abs(p.y - 0.075) - 0.018));
		d = min(d, length(q - vec2(0.0, 0.245)) - 0.10); d = min(d, min(eg_seg(q, vec2(0.16, 0.10), vec2(0.34, 0.24)), eg_seg(q, vec2(0.34, 0.24), vec2(0.24, 0.38))) - 0.030);
		return min(d, min(eg_seg(q, vec2(0.20, -0.06), vec2(0.40, -0.10)), eg_seg(q, vec2(0.18, -0.20), vec2(0.34, -0.38))) - 0.028);
	}
	if (k == 8) { float r = length((p - vec2(0.0, 0.24)) * vec2(1.25, 0.9)); return min(max(abs(r - 0.145) - 0.045, -9.0), min(eg_box(p - vec2(0.0, -0.20), vec2(0.048, 0.22)), eg_box(p - vec2(0.0, 0.03), vec2(0.26, 0.045)))); }       // the looped cross
	if (k == 9) { float d = max(abs(length(p - vec2(0.0, 0.26)) - 0.42) - 0.045, p.y - 0.10); return min(d, max(max(abs(p.x) - 0.40, abs(p.y - 0.07) - 0.035), -9.0)); }     // a bowl
	if (k == 10) { float a = atan(p.x, p.y), r = length(p), s = abs(fract(a * 5.0 / 6.2832 + 0.5) * 2.0 - 1.0); return r - mix(0.13, 0.36, pow(s, 2.0)); }   // a star
	vec2 q = vec2(abs(p.x), p.y); float d = eg_seg(p, vec2(0.0, -0.40), vec2(0.0, 0.10)) - 0.040; for (int i = 0; i < 3; i++) { float a = float(i) * 0.55; d = min(d, max(length(q - vec2(sin(a), cos(a)) * 0.24 - vec2(0.0, 0.05)) - 0.105 + 0.02 * float(i), -9.0)); } return d;       // a flower
}
