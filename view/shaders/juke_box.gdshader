shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// The box itself, of our own make: an arch of coloured light with bubbles in it, records that change, a needle, a cloth of gold with a fan of chrome over it.
uniform float boom_t = 99.0;
uniform float drive = 0.0;
uniform float flip = 0.0;             // the record that is just being changed, 0..1
float bx(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float sg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
vec3 chr(float y) { return y > 0.0 ? mix(vec3(0.90, 0.96, 1.0), vec3(0.13, 0.24, 0.42), smoothstep(0.0, 0.8, y)) : mix(vec3(0.05, 0.03, 0.05), vec3(0.85, 0.52, 0.40), smoothstep(0.0, -0.9, y)); }
vec3 hue(float s) { s = fract(s) * 4.0; vec3 a = vec3(1.0, 0.36, 0.05), b = vec3(1.0, 0.10, 0.28), d = vec3(0.55, 0.14, 0.95), e = vec3(0.10, 0.85, 0.42);
	return s < 1.0 ? mix(a, b, s) : (s < 2.0 ? mix(b, d, s - 1.0) : (s < 3.0 ? mix(d, e, s - 2.0) : mix(e, a, s - 3.0))); }
void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y) * vec2(9.6, 15.6) - vec2(0.0, 0.6);           // 0,0: where it stands
	float px = fwidth(p.x) * 1.1;
	float j = 0.05 * exp(-boom_t * 2.0) * sin(boom_t * 50.0);
	p.x += j;
	const float W = 3.75, T = 9.6;
	float d = p.y > T ? length(p - vec2(0.0, T)) - W : abs(p.x) - W;
	d = max(d, -p.y + 0.25);
	float s = p.y > T ? T + atan(abs(p.x), p.y - T) * -W + 1.5708 * W : p.y;            // the way along the arch from the floor up
	vec3 c = vec3(0.0); float a = smoothstep(px, -px, d);
	float t = -d, pow_ = 0.80 + 0.10 * heat + 0.30 * beat * min(heat, 1.5) * 0.5 + 0.35 * drive;
	float roll = clock * 0.07 + heat_t * 0.05 + drive * clock * 0.25;
	vec2 rn = p.y > T ? normalize(p - vec2(0.0, T)) : vec2(sign(p.x), 0.0);
	if (t < 0.22) c = chr(rn.y * 0.6 + (t - 0.11) * 6.0 * (rn.x < 0.0 ? 1.0 : -1.0)) * 0.9;
	else if (t < 1.18) {
		float q = (t - 0.70) / 0.48;                                                     // the plastic, lit from inside; marbled
		vec3 h = hue(s * 0.075 - roll);
		float mar = vnoise(vec2(s * 1.1, q * 1.6) + 5.0 + vnoise(vec2(s, q) * 2.0));
		c = h * (0.45 + 0.75 * sqrt(max(1.0 - q * q, 0.0)) * (0.6 + 0.7 * mar)) * pow_;
		c += vec3(1.0, 0.85, 0.6) * smoothstep(0.10, 0.0, abs(q + 0.62)) * 0.30;
		c *= 1.0 - 0.7 * smoothstep(0.03, 0.0, abs(fract(s * 0.42) - 0.5) - 0.02);       // its bands
		float b = (t - 0.70) / 0.17;                                                     // the glass tube with the bubbles
		if (abs(b) < 1.0) {
			c = mix(h, vec3(1.0, 0.80, 0.45), 0.55) * (0.55 + 0.75 * sqrt(1.0 - b * b)) * pow_;
			for (int i = 0; i < 2; i++) {
				float f = float(i), w = s * (2.2 + f) - clock * (1.7 + f * 0.9) - heat_t * (1.0 + 0.3 * f), r = ihash(vec2(floor(w), f + 3.0 * sign(p.x)));
				vec2 e = vec2((b * 0.17 - (r - 0.5) * 0.15) * (2.2 + f), fract(w) - 0.5);
				c += vec3(1.0, 0.95, 0.8) * (smoothstep(0.07, 0.0, abs(length(e) - 0.14 - 0.10 * r)) + smoothstep(0.08, 0.0, length(e + vec2(0.05, -0.06)))) * 0.9;
			}
			c += smoothstep(0.2, 0.0, abs(b + 0.45)) * 0.35;
		}
	} else if (t < 1.36) c = chr(rn.y * 0.5 + (t - 1.27) * 8.0 * (rn.x < 0.0 ? 1.0 : -1.0)) * 0.85;
	else {
		if (p.y > 6.5) {                                                                  // the window: the records and the one that plays
			c = mix(vec3(0.16, 0.030, 0.018), vec3(0.030, 0.008, 0.020), smoothstep(7.0, 12.0, p.y)) + vec3(1.0, 0.45, 0.15) * 0.20 * exp(-length(p - vec2(0.0, 12.3)) * 0.7) * pow_;
			float rk = abs(p.x) < 2.2 ? fract(p.x * 4.2) : 0.5;                          // a rack of them, seen from the edge
			float hh = 10.7 + 0.45 * cos(p.x * 1.1);
			if (p.y > 8.5 && p.y < hh && abs(p.x) < 2.2) { float r = ihash(vec2(floor(p.x * 4.2), 3.0)); c = mix(c, mix(vec3(0.04), hue(r) * 0.7, step(abs(p.y - 9.6), 0.42)) * (0.5 + 0.7 * smoothstep(0.1, 0.4, rk)), smoothstep(0.10, 0.16, rk) * smoothstep(0.90, 0.84, rk)); }
			// one goes over: up, and down on the plate
			float fy = 7.75 + 2.4 * sin(3.1416 * flip); vec2 e = (p - vec2(0.0, fy)) * vec2(1.0, mix(3.3, 1.05, sin(3.1416 * flip)));
			c = mix(c, vec3(0.55, 0.48, 0.40) * (0.5 + 0.5 * smoothstep(-0.3, 0.3, p.x)), smoothstep(px, -px, length((p - vec2(0.0, 7.55)) * vec2(1.0, 3.3)) - 2.05));
			float r = length(e), an = atan(e.y, e.x);
			vec3 rc = vec3(0.022) + vec3(0.8, 0.65, 0.6) * pow(abs(cos(an - 0.7)), 18.0) * 0.5 * (0.7 + 0.3 * sin(r * 45.0));
			float sp = an + clock * 2.6 + heat_t * 0.8;
			rc = mix(rc, mix(vec3(0.95, 0.85, 0.60), vec3(0.85, 0.08, 0.14), step(0.5, fract(sp / 3.1416))), smoothstep(px, -px, r - 0.72));
			rc = mix(rc, vec3(0.9), smoothstep(px, -px, r - 0.10));
			c = mix(c, rc, smoothstep(px, -px, r - 1.90));
			float ne = sg(p, vec2(2.1, 9.0), vec2(1.15 - 0.3 * sin(clock * 0.1), 7.85)) - 0.07; c = mix(c, vec3(0.90, 0.88, 0.85), smoothstep(px, -px, ne) * (1.0 - step(0.05, flip)));
			c += vec3(1.0) * smoothstep(0.05, 0.0, abs(p.x * 0.6 + p.y - 11.0) - 0.22) * 0.06;
		} else if (p.y > 4.75) {                                                          // what one can choose: small cards, keys
			c = vec3(0.55, 0.45, 0.30) * 0.5;
			vec2 q = vec2(p.x * 1.28, (p.y - 5.35) * 2.6), i = floor(q), f = fract(q);
			if (p.y > 5.35) {
				bool on_ = ihash(i + floor(clock * 0.4)) > 0.80;
				c = mix(vec3(0.95, 0.86, 0.62), vec3(1.0, 0.95, 0.8), on_ ? 1.0 : 0.0) * (on_ ? 1.1 : 0.72);
				c = mix(c, vec3(0.75, 0.10, 0.12), step(abs(f.y - 0.5), 0.09));
				c = mix(c, vec3(0.15, 0.08, 0.10), step(abs(abs(f.y - 0.5) - 0.27), 0.05) * step(0.5, vnoise(vec2(p.x * 11.0, i.y * 5.0 + step(0.5, f.y)))) * step(abs(f.x - 0.5), 0.36));
				c *= 1.0 - 0.8 * step(0.46, max(abs(f.x - 0.5), abs(f.y - 0.5)));
			} else { float k = fract(p.x * 2.6) - 0.5, ki = floor(p.x * 2.6); bool dn = ihash(vec2(ki, floor(clock * 1.5 + heat_t))) > 0.86;
				float b = bx(vec2(k / 2.6, p.y - 5.05), vec2(0.14, 0.17), 0.05); c = mix(chr(0.4) * 0.5, dn ? hue(ki * 0.17) * 1.2 : vec3(0.86, 0.80, 0.70) * (0.6 + 0.6 * smoothstep(-0.15, 0.15, p.y - 5.05)), smoothstep(px, -px, b)); }
		} else {                                                                          // the cloth, and the fan over it
			vec2 w = fract(p * 5.0) - 0.5;
			c = vec3(0.62, 0.34, 0.08) * (0.35 + 0.6 * step(0.0, w.x * w.y)) * (0.5 + 0.35 * pow_ * exp(-length(p - vec2(0.0, 0.8)) * 0.28));
			vec2 q = p - vec2(0.0, 0.55); float an = atan(q.x, q.y), r = length(q);
			float ri = abs(fract(an * 3.5 + 0.5) - 0.5) / 3.5 * r;
			c *= 1.0 - 0.5 * smoothstep(0.22, 0.08, ri);
			c = mix(c, chr(sin(an * 3.0) * 0.5 + (fract(an * 3.5) - 0.5) * 0.9), smoothstep(px, -px, ri - 0.075) * step(0.9, r));
			float ro = abs(r - 3.35) - 0.10; c = mix(c, chr((r - 3.35) * 7.0), smoothstep(px, -px, ro));
			c = mix(c, hue(r * 0.4 - roll * 3.0) * (0.55 + 0.6 * pow_), smoothstep(px, -px, r - 0.92)); c = mix(c, chr((r - 0.95) * 9.0), smoothstep(px, -px, abs(r - 0.95) - 0.09));
			float st = r - mix(0.20, 0.72, pow(abs(fract(atan(q.x, q.y - 0.02) * 5.0 / 6.2832) * 2.0 - 1.0), 1.7)); c = mix(c, vec3(1.0, 0.92, 0.66), smoothstep(px, -px, st));
		}
		c *= 1.0 - 0.6 * smoothstep(1.62, 1.36, t);
		c = mix(c, chr((p.y - 6.5) * 7.0) * 0.9, smoothstep(px, -px, abs(p.y - 6.5) - 0.12)); c = mix(c, chr((p.y - 4.72) * 9.0) * 0.9, smoothstep(px, -px, abs(p.y - 4.72) - 0.09));
	}
	if (p.y < 0.75 && a > 0.0) c = chr(p.x * 0.25 + sin(p.y * 16.0) * 0.4) * 0.75;
	// its shine on the air round it
	vec3 h = hue(s * 0.075 - roll);
	float gl = exp(-max(d, 0.0) * 2.1) * (0.34 + 0.16 * beat * min(heat, 2.0) + 0.25 * drive) * smoothstep(1.05, 0.2, max(d, 0.0)) * step(0.0, p.y + 0.3);
	ALBEDO = shown(mix(h, c, a)); ALPHA = max(a, gl);
}
