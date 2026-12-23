shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// Shelves up to the ceiling, every book another; things stand between them; a clock, a ladder on rails that rolls to where it is wanted, a green lamp's light.
// In OVERDRIVE what is on the backs begins to shine.
uniform float boom_t = 99.0;
uniform float drive = 0.0;
uniform float ladder = 0.0;
float bx(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float sg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
vec3 wood(vec2 p, float along) { float n = vnoise(vec2(p.x * mix(9.0, 0.8, along), p.y * mix(0.8, 9.0, along))); return mix(vec3(0.085, 0.034, 0.016), vec3(0.20, 0.088, 0.036), n); }
vec3 bookc(float h) { return h < 0.2 ? vec3(0.34, 0.055, 0.050) : (h < 0.4 ? vec3(0.055, 0.17, 0.12) : (h < 0.55 ? vec3(0.070, 0.10, 0.24) : (h < 0.72 ? vec3(0.36, 0.20, 0.065) : (h < 0.88 ? vec3(0.17, 0.075, 0.045) : vec3(0.42, 0.33, 0.21))))); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);
	float j = boom_t < 1.6 ? exp(-boom_t * 2.6) : 0.0;
	p += vec2(sin(boom_t * 61.0), cos(boom_t * 53.0)) * 0.10 * j;
	float px = fwidth(p.x) * 1.1;
	const float H = 3.25, B = 9.2;                                   // a shelf's height; a case's width
	vec3 gold = vec3(1.0, 0.66, 0.22);
	vec3 c; float glow = 0.0;
	float bay = (p.x + 4.6) / B, bi = floor(bay), bxx = (bay - bi) * B;
	float ry = (p.y - 1.55) / H, ri = floor(ry), y = (ry - ri) * H;
	bool post = bxx < 0.62;
	if (p.y < 1.55) {                                               // the panels below, the floor with its carpet
		if (p.y < -1.3) { vec2 q = p * vec2(0.5, 1.6); c = wood(p, 1.0) * 1.5 * (0.7 + 0.5 * ihash(floor(q))); c *= 1.0 - 0.5 * smoothstep(0.46, 0.5, abs(fract(q.y) - 0.5)); }
		else { vec2 q = vec2(bxx - 4.9, p.y - 0.15); float d = bx(vec2(mod(q.x + 2.15, 4.3) - 2.15, q.y), vec2(1.75, 1.0), 0.1); c = wood(p, 0.0) * 1.05; c *= 1.0 + 0.5 * smoothstep(0.12, 0.0, abs(d)) * sign(q.y + 0.2); if (abs(p.y - 1.35) < 0.2) c *= 1.7 * smoothstep(-0.2, 0.2, p.y - 1.35) + 0.4; }
	} else if (post) {
		float f = bxx / 0.62; c = wood(p, 0.0) * (0.65 + 0.9 * sin(f * 3.14159)); c *= 1.0 - 0.45 * step(0.75, abs(fract(f * 3.0) - 0.5) * 2.0);
		float cap = length(vec2(bxx - 0.31, y - 0.2)) - 0.22; c = mix(c, gold * (0.35 + 0.35 * step(0.0, y - 0.2)), smoothstep(px, -px, abs(cap) - 0.04));
	} else {
		c = wood(p, 1.0) * 0.16;                                    // the back of the case, in shade
		float seed = bi * 17.0 + ri * 5.0;
		float x = bxx - 0.62;
		// where something else stands instead of books
		float gap = 1.0 + 6.0 * ihash(vec2(seed, 3.0)), what = ihash(vec2(seed, 8.0));
		vec2 g = vec2(x - gap - 0.8, y);
		bool thing = abs(g.x) < 0.95 && what < 0.62;
		float v = x * 2.15, id = floor(v), f = fract(v);
		// books of two widths: some take two places
		float pr = ihash(vec2(floor(id * 0.5), seed)); if (pr > 0.62) { id = floor(id * 0.5) * 2.0; f = fract(v * 0.5); }
		float wd = pr > 0.62 ? 2.0 : 1.0;
		float h = ihash(vec2(id, seed + 1.0)), h2 = ihash(vec2(id, seed + 2.0)), hh = 2.05 + 0.75 * h2;
		// one of them slides out a little, in and out, as if somebody were looking for something
		float pull = smoothstep(0.93, 1.0, sin(clock * 0.35 + h * 80.0 + heat_t * 0.10)) * step(0.7, h2);
		if (!thing && y < hh && y > 0.22) {
			vec3 b = bookc(h) * (0.75 + 0.5 * h2);
			float r = sin(f * 3.14159);
			c = b * (0.28 + 0.95 * pow(r, 0.7)) * (1.0 + 0.5 * pull);
			c += vec3(0.5, 0.4, 0.3) * smoothstep(0.14, 0.0, abs(f - 0.33)) * 0.16;
			float yy = (y - 0.22) / (hh - 0.22), bn = min(abs(yy - 0.16), min(abs(yy - 0.84), abs(yy - 0.66)));
			float gl = smoothstep(0.018, 0.008, bn) + step(abs(yy - 0.75), 0.05) * step(0.4, vnoise(vec2(f * 9.0 * wd + id * 7.0, floor(yy * 40.0)))) * step(abs(f - 0.5), 0.34);
			if (h2 > 0.6) gl += smoothstep(0.10, 0.06, length(vec2((f - 0.5) * 0.46 * wd, (yy - 0.42) * hh)) - 0.02);
			gl = min(gl, 1.0) * smoothstep(0.02, 0.2, r);
			c = mix(c, gold * (0.30 + 0.45 * r), gl * 0.85);
			glow += gl * (0.6 + 0.4 * sin(clock * 2.0 + h * 40.0 + heat_t));
			c *= 1.0 - 0.55 * smoothstep(hh - 0.10, hh, y);
		} else if (thing) {
			if (what < 0.16) {                                       // a small globe
				float r = length(g - vec2(0.0, 1.45)); vec2 q = (g - vec2(0.0, 1.45)) / 0.78;
				c = mix(c, gold * 0.4, smoothstep(px, -px, abs(r - 0.92) - 0.045) * step(g.x * 0.5 + g.y, 1.9) + smoothstep(px, -px, bx(g - vec2(0.0, 0.32), vec2(0.45, 0.10), 0.05)));
				float lon = asin(clamp(q.x / sqrt(max(1.0 - q.y * q.y, 0.01)), -1.0, 1.0)) + clock * 0.25;
				vec3 e = mix(vec3(0.10, 0.22, 0.26), vec3(0.46, 0.34, 0.15), smoothstep(0.50, 0.56, vnoise(vec2(lon * 1.5, q.y * 2.0) + 4.0)));
				c = mix(c, e * (0.35 + 0.9 * smoothstep(-0.8, 0.8, q.y - q.x)), smoothstep(px, -px, r - 0.78));
			} else if (what < 0.32) {                                // an hourglass
				vec2 q = g - vec2(0.0, 1.4); float w = 0.10 + 0.42 * abs(q.y) * smoothstep(1.05, 0.6, abs(q.y)); float d = max(abs(q.x) - w, abs(q.y) - 0.9);
				float s = fract(clock * 0.03); vec3 sa = vec3(0.85, 0.58, 0.24);
				c = mix(c, vec3(0.20, 0.22, 0.20), smoothstep(px, -px, d) * 0.8);
				c = mix(c, sa * 0.8, smoothstep(px, -px, d + 0.04) * (step(0.0, q.y) * step(q.y, 0.75 - 0.6 * s) + step(q.y, -0.85 + 0.6 * s - 0.5 * abs(q.x)) + step(abs(q.x), 0.025) * step(q.y, 0.0)));
				c = mix(c, gold * 0.45, smoothstep(px, -px, bx(vec2(q.x, abs(q.y) - 0.98), vec2(0.58, 0.09), 0.04)));
			} else if (what < 0.47) {                                // a candle that burns
				c = mix(c, vec3(0.80, 0.70, 0.52) * (0.6 + 0.4 * smoothstep(0.2, -0.2, g.x)), smoothstep(px, -px, bx(g - vec2(0.0, 0.85), vec2(0.20, 0.55), 0.05)));
				c = mix(c, gold * 0.4, smoothstep(px, -px, length((g - vec2(0.0, 0.32)) * vec2(1.0, 4.0)) - 0.5));
				vec2 q = g - vec2(0.03 * sin(clock * 7.0), 1.62); float fl = length(vec2(q.x * 2.4, q.y - 0.1 * abs(q.x))) - 0.20;
				c = mix(c, vec3(1.0, 0.80, 0.35), smoothstep(px * 2.0, -px * 2.0, fl)); c += vec3(1.0, 0.50, 0.15) * exp(-length(q) * 1.9) * (0.45 + 0.06 * sin(clock * 11.0) + 0.1 * heat * beat);
			} else {                                                  // books that lie one on the other
				float k = floor((y - 0.22) / 0.36); if (y > 0.22 && k < 4.0) { float hk = ihash(vec2(k, seed)); float d = abs(g.x + 0.2 * (hk - 0.5)) - 0.62 - 0.2 * hk; vec3 b = bookc(hk); float q = fract((y - 0.22) / 0.36); c = mix(c, b * (0.4 + 0.8 * sin(q * 3.14159)), smoothstep(px, -px, d)); float l = smoothstep(0.04, 0.02, abs(abs(g.x) - 0.42)) * step(d, 0.0); c = mix(c, gold * 0.5, l); glow += l * 0.5; }
			}
		}
		c *= 0.50 + 0.50 * smoothstep(H, H - 1.1, y) ;                // the shelf above throws its shade
		if (y > H - 0.0 || y < 0.22) { c = wood(p, 1.0) * (y < 0.05 ? 0.5 : 1.45) * (0.8 + 0.4 * smoothstep(0.0, 0.2, y)); }
	}
	// a round clock on the right-hand case, its pendulum
	vec2 k = p - vec2(14.3, 17.0);
	if (abs(k.x) < 3.2 && k.y > -6.2) {
		float t = clock * 0.8, sw = 0.30 * sin(clock * 3.1416);
		vec2 q = k - vec2(0.0, -1.0); q = vec2(q.x * cos(sw) - q.y * sin(sw), q.x * sin(sw) + q.y * cos(sw));
		float ca = bx(k - vec2(0.0, -2.9), vec2(1.45, 2.6), 0.2);
		c *= 1.0 - 0.5 * smoothstep(0.7, 0.0, ca); c = mix(c, wood(p, 0.0) * 1.5, smoothstep(px, -px, ca)); c = mix(c, vec3(0.020, 0.012, 0.010), smoothstep(px, -px, ca + 0.28));
		if (ca < -0.28) { c = mix(c, gold * 0.6, smoothstep(px, -px, max(abs(q.x) - 0.05, abs(q.y + 1.6) - 1.7))); c = mix(c, gold * (0.45 + 0.6 * smoothstep(-0.5, 0.5, q.y + 3.3 - q.x)), smoothstep(px, -px, length(q - vec2(0.0, -3.3)) - 0.56)); }
		float r = length(k); c = mix(c, wood(p, 0.0) * 2.0 * (0.7 + 0.5 * smoothstep(-2.0, 2.0, k.y - k.x)), smoothstep(px, -px, r - 2.25)); c = mix(c, gold * 0.6, smoothstep(px, -px, abs(r - 1.86) - 0.09));
		c = mix(c, vec3(0.86, 0.76, 0.56) * (0.80 + 0.1 * k.y), smoothstep(px, -px, r - 1.77));
		float an = atan(k.x, k.y) / 6.2832; float tk = abs(fract(an * 12.0 + 0.5) - 0.5) / 12.0 * 6.2832 * r;
		c = mix(c, vec3(0.07, 0.04, 0.03), smoothstep(px, -px, max(tk - 0.055, max(1.32 - r, r - 1.62))));
		float a1 = clock * 0.02 + heat_t * 0.05 + 1.1, a2 = a1 * 12.0;
		c = mix(c, vec3(0.07, 0.04, 0.03), smoothstep(px, -px, min(sg(k, vec2(0.0), vec2(sin(a1), cos(a1)) * 0.95) - 0.085, sg(k, vec2(0.0), vec2(sin(a2), cos(a2)) * 1.42) - 0.05)));
	}
	// the ladder, on its rail
	c = mix(c, gold * (0.25 + 0.5 * smoothstep(-0.1, 0.1, p.y - 18.6)), smoothstep(px, -px, abs(p.y - 18.6) - 0.11));
	vec2 l = p - vec2(-14.6 + 3.2 * ladder, 0.0); l.x += (18.6 - l.y) * 0.075;
	if (l.y < 19.3 && l.y > -1.7) {
		float side = abs(abs(l.x) - 1.12) - 0.17, st = max(abs(fract(l.y * 0.62) - 0.5) / 0.62 - 0.12, abs(l.x) - 1.1);
		vec2 sh = l - vec2(0.55, -0.5); float shd = min(abs(abs(sh.x) - 1.12) - 0.17, max(abs(fract(sh.y * 0.62) - 0.5) / 0.62 - 0.12, abs(sh.x) - 1.1));
		c *= 1.0 - 0.55 * smoothstep(0.22, -0.05, shd);
		c = mix(c, vec3(0.42, 0.20, 0.075) * (0.55 + 0.75 * smoothstep(-0.17, 0.17, -(abs(l.x) - 1.12))) * (0.85 + 0.3 * vnoise(l * vec2(12.0, 1.0))), smoothstep(px, -px, side));
		c = mix(c, vec3(0.46, 0.23, 0.085) * (0.5 + 0.9 * smoothstep(0.1, 0.65, fract(l.y * 0.62))), smoothstep(px, -px, st));
		c = mix(c, gold * 0.6, smoothstep(px, -px, length(vec2(abs(l.x) - 1.12, l.y + 1.35)) - 0.32) + smoothstep(px, -px, bx(vec2(abs(l.x) - 1.12, l.y - 18.65), vec2(0.24, 0.34), 0.1)));
	}
	// light: warm lamps on both sides, dark towards the ceiling
	float L = 0.34 + 1.25 * exp(-length((p - vec2(-15.0, 6.5)) * vec2(0.8, 0.62)) * 0.24) + 1.05 * exp(-length((p - vec2(14.5, 9.5)) * vec2(0.8, 0.55)) * 0.22);
	L *= 1.0 + 0.05 * sin(clock * 1.3) + 0.10 * heat * beat * 0.33;
	c *= vec3(1.28, 1.0, 0.74) * L * 1.35;
	c += gold * glow * (0.10 * min(heat, 2.0) * beat + 1.5 * drive * (0.6 + 0.6 * beat));
	c *= mix(vec3(1.0), vec3(1.15, 0.55, 0.50), mood.x * 0.6);
	ALBEDO = shown(c);
}
