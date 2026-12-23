shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// The city's ground, straight below: avenues and streets with their marks, pavements, zebra crossings, a park with a pond, squares. In blocks of the
// world: its middle is under the well's. night: the lamps are on.
uniform float night = 0.0;
uniform float deck = 0.0;                   // 1: a road on stilts, over all of that
uniform vec2 span = vec2(74.6, 46.6);
const vec2 CELL = vec2(15.0, 13.0);
const float ROAD = 2.35;                    // half as wide as a street
void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.0, -1.0) * span;
	float px = fwidth(p.x);
	vec2 g = p / CELL + vec2(0.5, 0.5), i = floor(g), f = (fract(g) - 0.5) * CELL;          // f: from the block's middle
	vec2 a = CELL * 0.5 - abs(f);                                                     // from the middle of the streets round it
	bool park = i == vec2(-2.0, 0.0) || i == vec2(2.0, 1.0) || i == vec2(1.0, -1.0);
	if (deck > 0.5) { a = vec2(abs(p.x), 99.0); f = vec2(0.0); }
	bool vr = a.x < ROAD, hr = a.y < ROAD;
	vec3 c;
	float gr = vnoise(p * 5.0), la = 0.0;
	vec3 tar = vec3(0.060, 0.064, 0.074) * (0.80 + 0.30 * gr);
	if (vr || hr) {
		c = tar;
		if (vr != hr) {
			float x = vr ? a.x : a.y, y = vr ? p.y : p.x, far = vr ? a.y : a.x;                  // across, along, how near the crossing
			c = mix(c, vec3(0.62, 0.44, 0.06), smoothstep(px, 0.0, abs(x - 0.10) - 0.045) * step(ROAD + 1.4, far));
			c = mix(c, vec3(0.50), smoothstep(px, 0.0, abs(x - 1.20) - 0.045) * step(0.45, fract(y * 0.42)) * step(ROAD + 1.4, far));
			if (far < ROAD + 1.15 && far > ROAD + 0.25) c = mix(c, vec3(0.60), smoothstep(0.12, 0.08, abs(fract(x * 1.25) - 0.5) - 0.12));       // stripes to walk on
			c *= 0.85 + 0.15 * smoothstep(0.0, 0.4, ROAD - x);
			la = exp(-pow((x - 1.2) * 0.75, 2.0)) * exp(-pow((fract(y / 6.5) - 0.5) * 3.4, 2.0));
		} else la = 0.5;
	} else {
		vec2 b = a - ROAD;
		float e = min(b.x, b.y);
		if (e < 0.10) c = vec3(0.34, 0.33, 0.31);
		else if (e < 0.95) { vec2 t = abs(fract(p * 1.4) - 0.5); c = vec3(0.21, 0.20, 0.185) * (0.85 + 0.2 * gr) * (1.0 - 0.25 * step(0.46, max(t.x, t.y))); la = 0.45 * exp(-e); }
		else {
			// what lies between the houses: yards and grass; now and then nothing but a park
			c = mix(vec3(0.045, 0.125, 0.030), vec3(0.11, 0.21, 0.050), vnoise(p * 1.1) * 0.7 + 0.3 * gr);
			if (park) {
				float pth = abs(length(f) - 3.35 - 0.3 * sin(atan(f.y, f.x) * 3.0));
				c = mix(c, vec3(0.42, 0.33, 0.20), smoothstep(px, 0.0, min(pth, abs(f.x + f.y * 0.4)) - 0.22));
				vec2 w = f - vec2(0.2, 0.0);
				float pd = length(w * vec2(0.75, 1.1)) - 1.90 - 0.18 * sin(atan(w.y, w.x) * 3.0 + 1.0);
				if (pd < 0.0) c = mix(vec3(0.030, 0.17, 0.22), vec3(0.10, 0.36, 0.40), vnoise(w * 3.0 + vec2(clock * 0.3, 0.0))) * (1.0 + 0.5 * smoothstep(0.04, 0.0, abs(fract(length(w) * 1.3 - clock * 0.25) - 0.5)) * 0.4);
				else if (pd < 0.16) c = vec3(0.40, 0.36, 0.28);
			} else c = mix(c, vec3(0.19, 0.18, 0.165), 0.75);
		}
	}
	vec3 dk = c * vec3(0.16, 0.18, 0.40) + vec3(1.0, 0.52, 0.17) * la * (0.05 + 1.1 * c.g);
	c = mix(c, dk, night);
	if (deck > 0.5 && a.x > ROAD - 0.22) c = mix(vec3(0.42, 0.41, 0.40), vec3(0.75, 0.48, 0.12), night * (0.35 + 0.4 * la));
	c *= 1.0 + 0.2 * mood.w;
	c = mix(c, c * vec3(1.0, 0.5, 0.42), mood.x * 0.4);
	ALBEDO = shown(c);
}
