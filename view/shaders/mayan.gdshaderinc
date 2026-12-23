// Signs of our own for carved stone (they say nothing): p -0.5..0.5; under 0 in the sign
float my_seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
float my_box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float my_spiral(vec2 p, float r0) { float l = length(p), a = atan(p.y, p.x) / 6.2832; return max((0.25 - abs(fract(l / r0 * 1.6 - a) - 0.5)) * -1.0 * r0 / 1.6 + 0.02, l - r0); }
float my_sign(int k, vec2 p) {
	if (k == 0) return my_spiral(p, 0.34);                                                                                                     // a shell
	if (k == 1) { float d = my_box(p - vec2(0.0, -0.21), vec2(0.34, 0.055), 0.04); d = min(d, my_box(p - vec2(0.0, -0.05), vec2(0.34, 0.055), 0.04)); for (int i = -1; i <= 1; i++) d = min(d, length(p - vec2(0.23 * float(i), 0.17)) - 0.085); return d; }      // bars and dots
	if (k == 2) { vec2 q = vec2(abs(p.x), p.y); float d = min(length(q - vec2(0.15, 0.10)) - 0.085, my_box(p - vec2(0.0, -0.17), vec2(0.20, 0.055), 0.03)); return min(d, abs(my_box(p, vec2(0.36, 0.34), 0.16)) - 0.035); }                                       // a face
	if (k == 3) { vec2 q = vec2(p.x, p.y + 0.30); float s = floor(clamp((0.40 - abs(q.x)) / 0.13, 0.0, 2.99)); return max(q.y - 0.19 * s - 0.04, max(-q.y, abs(q.x) - 0.40)); }                                                     // steps
	if (k == 4) { float d = min(abs(p.x - p.y), abs(p.x + p.y)) * 0.7071 - 0.05; d = max(d, my_box(p, vec2(0.33), 0.08)); return min(d, abs(my_box(p, vec2(0.35), 0.10)) - 0.03); }                                                       // crossed bands
	if (k == 5) { float r = length(p), a = atan(p.y, p.x); return min(r - 0.10, max(abs(r - 0.26) - 0.075, 0.09 - abs(fract(a * 1.2732) - 0.5) * r * 1.5)); }                                                                               // a flower
	if (k == 6) { float d = 9.0; for (int i = 0; i < 3; i++) d = min(d, max(abs(p.y - 0.22 + 0.21 * float(i) - 0.06 * sin(p.x * 14.0 + float(i))) - 0.042, abs(p.x) - 0.35)); return d; }                                                  // rain
	vec2 q = p; float d = abs(length(q * vec2(0.72, 1.15)) - 0.24) - 0.04; return min(d, length(q) - 0.095);                                                                                                                                        // an eye
}
