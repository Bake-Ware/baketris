shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "sub.gdshaderinc"
uniform vec3 ports[5];            // where it is cut, how wide
varying vec2 p;
varying vec3 wp;
void vertex() { p = VERTEX.xy; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {                 // the hull from inside: plates in courses, ribs, two coats of paint, what has run down it
	float ed = 99.0;
	vec2 to = vec2(0.0);
	for (int i = 0; i < 5; i++) {
		vec2 d = p - ports[i].xy;
		float r = length(d) - ports[i].z;
		if (r < ed) { ed = r; to = d; }
	}
	if (ed < 0.0) discard;
	float px = fwidth(p.x) + fwidth(p.y);
	vec2 sz = vec2(5.2, 4.4), g = p / sz;
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 f = (abs(fract(g) - 0.5) - 0.5) * -sz, id = floor(g);             // how far from a plate's edges
	float e = min(f.x, f.y);
	float ns = vnoise(p * 1.7), nf = vnoise(p * vec2(6.0, 5.0));
	vec3 c = p.y > 6.6 ? vec3(0.30, 0.42, 0.34) : vec3(0.045, 0.16, 0.19);
	c *= 0.82 + 0.30 * hash21(id + 20.0);
	float run = smoothstep(0.55, 0.9, vnoise(vec2(p.x * 3.0, p.y * 0.35))) * smoothstep(2.4, 0.0, abs(f.y - 0.9) + 0.6 * ns);
	c = mix(c, vec3(0.26, 0.10, 0.04), run * 0.55);
	c = mix(c, vec3(0.17, 0.065, 0.03), smoothstep(0.66, 0.74, vnoise(p * 3.1) * 0.40 + nf * 0.25 + vnoise(p * vec2(15.0, 12.0)) * 0.15 + 0.34 * exp(-e * 4.0)) * 0.9);
	vec3 n = vec3(0.0, 0.0, 1.0);
	n.xy += (vec2(vnoise(p * 0.7 + 0.15), vnoise(p.yx * 0.7 + 9.0)) - 0.5) * 0.35;       // no plate is quite flat
	c *= 1.0 - 0.6 * smoothstep(0.05 + px, 0.02, e);
	c *= 1.0 + 0.25 * smoothstep(0.05, 0.0, abs(e - 0.09)) * step(f.y, f.x);
	vec2 rv = vec2(fract(p.x / 0.65 + 0.5) - 0.5, fract(p.y / 0.55 + 0.5) - 0.5) * vec2(0.65, 0.55);
	rv = f.y < f.x ? vec2(rv.x, f.y - 0.26) : vec2(f.x - 0.26, rv.y);
	float r = length(rv);
	c *= 1.0 - 0.35 * smoothstep(0.17, 0.09, length(rv + vec2(0.0, 0.05)));
	float rm = smoothstep(0.095 + px * 0.5, 0.095 - px * 0.5, r);
	n.xy += rv / 0.095 * 0.9 * rm;
	c = mix(c, c * 1.5 + 0.03, rm);
	// a brass rail where the coats meet
	float ra = p.y - 6.6;
	float rl = smoothstep(0.17 + px * 0.5, 0.17 - px * 0.5, abs(ra));
	c = mix(c, vec3(0.62, 0.36, 0.12), rl);
	n.y += ra / 0.17 * 1.2 * rl;
	c *= 1.0 - 0.45 * smoothstep(0.7, 0.0, -ra - 0.17) * step(ra, -0.17);
	// the ribs
	float rx = abs(abs(p.x) - 12.4), rw = 0.75;
	float bump = 0.0;
	if (rx < rw + 0.8) {
		float sx = p.x - sign(p.x) * 12.4;
		c *= 1.0 - 0.55 * smoothstep(0.9, 0.0, rx - rw) * step(rw, rx);
		if (rx < rw) {
			float web = step(rx, rw - 0.22);
			c = mix(vec3(0.44, 0.52, 0.46), vec3(0.16, 0.21, 0.20), web) * (0.8 + 0.3 * ns);
			n = normalize(vec3(sx / rw * (web > 0.5 ? -0.5 : 0.7), 0.0, 1.0));
			vec2 h = vec2(sx, (fract(p.y / 2.6) - 0.5) * 2.6);                         // holes cut in it, to save weight
			float hr = length(h) - 0.34;
			c = mix(c, vec3(0.008, 0.012, 0.016), smoothstep(px, -px, hr));
			c = mix(c, vec3(0.50, 0.58, 0.52), smoothstep(px, -px, abs(hr - 0.06) - 0.05) * step(0.0, h.y + 0.1 + h.x * 0.4) * 0.5);
			c *= 1.0 - 0.5 * smoothstep(0.05, 0.0, abs(rx - rw + 0.22));
		}
	}
	// round a port: its shadow, and the sea's light that comes in
	c *= 1.0 - 0.60 * smoothstep(1.7, 0.6, ed) * (0.65 - 0.35 * to.y / max(length(to), 0.01));
	vec3 l = sb_light(wp, normalize(n));
	float cx = 1.0 - abs(vnoise(p * 0.85 + vec2(clock * 0.21, clock * 0.13)) + vnoise(p * 0.85 * 1.4 - vec2(clock * 0.17, -4.0)) - 1.0) * 3.2;
	vec3 sea = mix(vec3(0.10, 0.65, 0.85), sb_hue(clock * 0.07 + p.x * 0.03), drive_);
	l += sea * pow(max(cx, 0.0), 3.0) * exp(-ed * 0.35) * (0.45 + 0.9 * drive_);
	ALBEDO = shown(c * l * 1.35);
}
