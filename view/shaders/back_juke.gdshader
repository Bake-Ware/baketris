shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// A diner late in the evening: a counter with stools, shakes on it, a wide window with the road behind it and what is lit along it, a floor of
// chequers that mirrors the lamps. In OVERDRIVE coloured lights go round the room.
uniform float boom_t = 99.0;
uniform float drive = 0.0;
float bx(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float sg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
vec3 chr(float y) { return y > 0.0 ? mix(vec3(0.82, 0.90, 1.0), vec3(0.10, 0.22, 0.42), smoothstep(0.0, 0.8, y)) : mix(vec3(0.04, 0.02, 0.04), vec3(0.70, 0.42, 0.36), smoothstep(0.0, -0.9, y)); }
vec3 tube(float d, vec3 col, float w, float on_) { return (col * (exp(-max(d - w, 0.0) * 1.9) * 0.40 + exp(-max(d - w, 0.0) * 7.0) * 0.55) + (col * 0.3 + 0.75) * smoothstep(w, w * 0.4, d)) * on_; }
vec3 street(vec2 p, float px) {                       // p: 0,0 at the window's lower middle
	vec3 c = mix(vec3(0.32, 0.09, 0.25), vec3(0.020, 0.022, 0.085), smoothstep(1.0, 7.5, p.y));
	c += vec3(0.8, 0.85, 1.0) * smoothstep(0.10, 0.02, length(fract(p * 1.3) - 0.5)) * step(0.90, ihash(floor(p * 1.3))) * smoothstep(3.0, 6.0, p.y);
	float hill = 2.3 + 0.7 * sin(p.x * 0.35 + 1.0) + 0.25 * sin(p.x * 1.1);
	c = mix(c, vec3(0.045, 0.020, 0.070), smoothstep(px, -px, p.y - hill));
	c += vec3(1.0, 0.7, 0.35) * step(0.72, ihash(floor(p * vec2(3.0, 4.0)))) * smoothstep(0.16, 0.05, length(fract(p * vec2(3.0, 4.0)) - 0.5)) * step(1.5, p.y) * step(p.y, hill - 0.3) * 0.8;
	// a motel's sign over there: an arrow of bulbs that points down
	vec2 q = p - vec2(1.9, 5.0);
	float ar = min(sg(q, vec2(0.0, 1.5), vec2(0.0, -1.3)), min(sg(q, vec2(0.0, -1.3), vec2(-0.7, -0.55)), sg(q, vec2(0.0, -1.3), vec2(0.7, -0.55))));
	c = mix(c, vec3(0.02), smoothstep(px, -px, abs(q.x) - 0.06) * step(q.y, -1.3) * step(-3.2, q.y));
	float bl = 0.45 + 0.55 * step(0.5, fract(q.y * 0.9 + clock * 1.4));
	c += tube(ar, vec3(1.0, 0.30, 0.10), 0.08, bl);
	// the road, and who drives on it: fins, two round lamps
	c = mix(c, vec3(0.035, 0.028, 0.050) + 0.03 * vnoise(p * 6.0), smoothstep(px, -px, p.y - 1.25));
	c = mix(c, vec3(0.6, 0.5, 0.2), step(abs(p.y - 0.62), 0.04) * step(0.5, fract(p.x * 0.4)));
	for (int i = 0; i < 2; i++) {
		float f = float(i), dirn = i == 0 ? 1.0 : -1.0, sp = 21.0 + 9.0 * f;
		float w = (p.x * dirn - clock * (3.2 + f) - heat_t * 1.6) / sp + 0.5 * f, id = floor(w);
		vec2 b = vec2((fract(w) - 0.5) * sp, p.y - (i == 0 ? 0.42 : 0.95));
		if (abs(b.x) < 8.0) {
			vec3 bc = ihash(vec2(id, f)) < 0.33 ? vec3(0.10, 0.52, 0.56) : (ihash(vec2(id, f)) < 0.66 ? vec3(0.72, 0.16, 0.24) : vec3(0.78, 0.62, 0.30));
			float bo = bx(b - vec2(0.0, 0.42), vec2(2.2, 0.27), 0.14);
			bo = min(bo, max(max(-b.x - 2.35, b.x + 1.2), abs(b.y - 0.62 - 0.17 * (-b.x - 1.2)) - 0.12));       // its fin
			float ro = bx(b - vec2(-0.15, 0.86), vec2(1.05 - 0.45 * (b.y - 0.7), 0.24), 0.14);
			c = mix(c, bc * (0.35 + 0.9 * smoothstep(0.2, 0.7, b.y)), smoothstep(px, -px, min(bo, ro)));
			c = mix(c, vec3(0.05, 0.06, 0.10) + 0.12 * smoothstep(0.7, 1.1, b.y), smoothstep(px, -px, bx(b - vec2(-0.15, 0.84), vec2(0.90 - 0.45 * (b.y - 0.7), 0.17), 0.08)));
			c = mix(c, vec3(0.85), smoothstep(px, -px, max(abs(b.y - 0.42) - 0.03, abs(b.x) - 2.1)));
			for (int k = -1; k <= 1; k += 2) { float r = length(b - vec2(1.35 * float(k), 0.14)); c = mix(c, vec3(0.01), smoothstep(px, -px, r - 0.27)); c = mix(c, vec3(0.75), smoothstep(px, -px, r - 0.12)); }
			c += vec3(1.0, 0.88, 0.60) * (exp(-length(b - vec2(2.25, 0.45)) * 3.5) * 1.1 + smoothstep(0.5, 0.0, abs(b.y - 0.38) - 0.05 * (b.x - 2.2)) * smoothstep(7.5, 2.4, b.x) * step(2.3, b.x) * 0.35);
			c += vec3(1.0, 0.05, 0.05) * exp(-length(b - vec2(-2.3, 0.55)) * 4.5) * 1.2;
		}
	}
	c += vec3(0.6, 0.7, 0.9) * smoothstep(0.03, 0.0, abs(fract((p.x + p.y * 0.6) * 0.13) - 0.5) - 0.06) * 0.05;       // the pane
	return c;
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);
	if (boom_t < 1.4) p += vec2(sin(boom_t * 61.0), cos(boom_t * 53.0)) * 0.10 * exp(-boom_t * 3.5);
	float px = fwidth(p.x) * 1.1;
	float fl = (boom_t < 1.1 ? step(0.35, fract(boom_t * 9.0 + sin(boom_t * 40.0))) * 0.8 + 0.2 : 1.0) * (0.86 + 0.14 * beat * min(heat, 1.0));       // the neon starts at a blast
	vec3 pink = vec3(1.0, 0.16, 0.42), aqua = vec3(0.10, 0.85, 0.90), amber = vec3(1.0, 0.52, 0.10);
	vec3 c;
	const float FLOOR = 2.7;
	if (p.y > FLOOR) {
		// the wall: aqua panels above, a chrome band, tiles below
		c = mix(vec3(0.035, 0.145, 0.165), vec3(0.060, 0.235, 0.250), smoothstep(8.0, 18.0, p.y));
		c *= 0.92 + 0.08 * step(0.5, fract(p.x * 0.45));
		float s = abs(fract(p.x * 0.45) - 0.5); c *= 1.0 - 0.45 * smoothstep(0.485, 0.5, s) - 0.45 * smoothstep(0.015, 0.0, s);
		if (p.y < 7.6) {
			vec2 q = p * vec2(1.05, 2.1); q.x += 0.5 * mod(floor(q.y), 2.0); vec2 f = fract(q);
			c = mix(vec3(0.30, 0.045, 0.085), vec3(0.42, 0.075, 0.12), ihash(floor(q))) * (0.62 + 0.45 * f.y);
			c *= 1.0 - 0.55 * smoothstep(0.44, 0.49, max(abs(f.x - 0.5), abs(f.y - 0.5)));
			c += vec3(0.35, 0.25, 0.3) * smoothstep(0.06, 0.0, abs(f.y - 0.80)) * 0.5;
		}
		float b = abs(p.y - 7.9);
		if (b < 0.42) { float r = fract((p.y - 7.48) / 0.28) * 2.0 - 1.0; c = chr(r * 0.9) * 0.62; }
		// neon under the ceiling
		c += tube(abs(p.y - 20.7), pink, 0.10, fl) + tube(abs(p.y - 20.0), aqua, 0.08, fl);
		// light of the box on the left, of the window on the right, falls on the wall
		c += c * vec3(2.6, 1.3, 0.8) * exp(-length((p - vec2(-14.75, 8.0)) * vec2(0.9, 0.55)) * 0.32) * (1.1 + 0.35 * heat * beat);
		c *= mix(0.42, 1.0, exp(-abs(p.y - 20.3) * 0.22) + 0.75 * exp(-length((p - vec2(14.0, 6.5)) * vec2(0.35, 0.8)) * 0.35)) ;                       // (night in the corners)
		// the window
		vec2 w = p - vec2(14.3, 13.6);
		float d = bx(w, vec2(7.6, 4.6), 1.2);
		if (d < 0.6) {
			vec3 o = street(vec2(w.x, w.y + 4.3), px);
			c = mix(chr(clamp(-w.y / 4.6 + sin(d * 12.0) * 0.4, -1.0, 1.0)) * 0.7, o, smoothstep(px, -px, d));
			// blinds let down a little, stripes
			if (d < 0.0 && w.y > 3.2) { float f = fract(w.y * 2.6); c = mix(vec3(0.72, 0.60, 0.45), vec3(0.35, 0.22, 0.20), f) * 0.6; }
			// lettering would stand here: a cup of neon that steams
			vec2 q = w - vec2(-0.6, -0.4);
			float cu = abs(max(bx(q, vec2(1.15 + 0.18 * q.y, 0.80), 0.35), -9.0));
			cu = min(cu, max(abs(length(q - vec2(1.35, 0.10)) - 0.42), 1.15 + 0.18 * q.y - q.x));
			cu = min(cu, sg(q, vec2(-1.5, -1.05), vec2(1.5, -1.05)));
			c += tube(cu, amber, 0.055, fl);
			for (int i = -1; i <= 1; i++) { float x = q.x - 0.5 * float(i) - 0.14 * sin(q.y * 4.2 - clock * 2.0 - heat_t + float(i)); c += tube(max(abs(x), abs(q.y - 1.75) - 0.55), vec3(0.9, 0.45, 0.60), 0.045, fl * 0.9); }
		}
		c *= 1.0 - 0.45 * smoothstep(1.6, 0.0, d) * step(0.6, d);
	} else {
		// the floor
		float z = 5.2 / (FLOOR + 1.55 - p.y);
		vec2 q = vec2(p.x * z * 0.42, z * 5.4 - 1.0);
		float ck = mod(floor(q.x) + floor(q.y), 2.0);
		c = mix(vec3(0.030, 0.022, 0.032), vec3(0.60, 0.54, 0.50), ck);
		c *= 0.45 + 0.55 * smoothstep(4.5, 1.0, z);
		vec2 f = abs(fract(q) - 0.5); c *= 1.0 - 0.3 * smoothstep(0.48, 0.5, max(f.x, f.y));
		float dy = FLOOR - p.y;
		c += (vec3(1.0, 0.42, 0.18) * exp(-abs(p.x + 14.75) * 0.38) * (0.42 + 0.1 * heat * beat) + aqua * exp(-abs(p.x - 15.0) * 0.18) * 0.12 + pink * 0.05) * exp(-dy * 0.32) * (0.65 + 0.5 * ck);
		c *= 0.75 + 0.25 * smoothstep(0.0, 0.5, dy);
	}
	// the counter along the right and what stands under it
	if (p.x > 6.0) {
		float top = 5.9;
		float d = bx(p - vec2(26.0, (top + 0.6) * 0.5), vec2(18.0, (top - 0.6) * 0.5), 0.5);
		if (d < 0.0 && p.y < top - 0.75) {
			float f = fract(p.x * 1.1);
			c = mix(vec3(0.42, 0.035, 0.085), vec3(0.75, 0.10, 0.16), smoothstep(0.0, 0.5, f) * smoothstep(1.0, 0.5, f)) * (0.35 + 0.65 * smoothstep(0.5, 5.0, p.y));      // rolled red leather
			c += vec3(0.6, 0.3, 0.3) * smoothstep(0.08, 0.0, abs(f - 0.36)) * 0.35;
			if (abs(p.y - 1.5) < 0.2) c = chr((p.y - 1.5) * 4.0) * 0.6;
		}
		float t = bx(p - vec2(26.0, top - 0.38), vec2(18.6, 0.38), 0.18);
		if (t < 0.0) { float r = fract((p.y - top + 0.76) / 0.26) * 2.0 - 1.0; c = chr(r * 0.9) * (0.75 + 0.1 * sin(p.x)); }
		c = mix(c, vec3(0.90, 0.82, 0.68) * 0.75, smoothstep(px, -px, bx(p - vec2(26.2, top + 0.05), vec2(18.9, 0.09), 0.08)));
		// stools
		for (int i = 0; i < 4; i++) {
			vec2 q = p - vec2(9.3 + 3.6 * float(i), 0.0);
			if (abs(q.x) > 1.6) continue;
			float po = max(abs(q.x) - 0.17, abs(q.y - 1.0) - 2.0), ba = length((q - vec2(0.0, -1.1)) * vec2(1.0, 3.4)) - 1.0;
			c = mix(c, chr(q.x * 4.5) * 0.7, smoothstep(px, -px, po)); c = mix(c, chr(q.x) * 0.55, smoothstep(px, -px, ba));
			float se = bx(q - vec2(0.0, 3.35), vec2(1.32, 0.40), 0.38);
			float ph = q.x / 1.32; float tu = 0.5 + 0.5 * sin(asin(clamp(ph, -1.0, 1.0)) * 5.0 + clock * drive * 4.0 + float(i));
			c = mix(c, mix(vec3(0.03, 0.30, 0.34), vec3(0.10, 0.62, 0.64), tu * 0.5 + 0.3 * smoothstep(-0.3, 0.3, q.y - 3.35)) * (1.0 - 0.6 * ph * ph) + 0.30 * smoothstep(0.10, 0.0, abs(q.y - 3.58)) * smoothstep(0.7, 0.2, abs(ph + 0.2)), smoothstep(px, -px, se));
			c = mix(c, chr((q.y - 3.0) * 4.0) * 0.8, smoothstep(px, -px, bx(q - vec2(0.0, 2.98), vec2(1.36, 0.13), 0.1)));
		}
	}
	// a full round of coloured lights
	if (drive > 0.01) {
		vec2 q = p - vec2(0.0, 23.0); float a = atan(q.x, -q.y);
		float t = clock * 0.5 + heat_t * 0.12;
		c += (pink * pow(max(cos((a + t) * 5.0), 0.0), 18.0) + aqua * pow(max(cos((a - t * 0.8) * 4.0 + 1.0), 0.0), 18.0) + amber * pow(max(cos((a + t * 0.6) * 3.0 + 2.0), 0.0), 26.0)) * drive * (0.28 + 0.2 * beat);
		vec2 g = vec2(a * 9.0 + t * 3.0, length(q) * 0.55), gi = floor(g);
		c += mix(vec3(1.0, 0.8, 0.9), aqua, ihash(gi)) * smoothstep(0.22, 0.05, length(g - gi - 0.5)) * step(0.55, ihash(gi + 7.0)) * drive * 0.55;
	}
	c = mix(c, c * vec3(1.2, 0.35, 0.40), mood.x * 0.55);
	ALBEDO = shown(c);
}
