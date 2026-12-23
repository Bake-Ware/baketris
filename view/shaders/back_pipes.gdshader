shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// Under the city: a hall of pipes, three walls of them one behind the other, wet and steaming. Some have glass in them and there the goo
// goes by; a clear sends a gush through all of it, a blast bursts it and it comes down in sheets.
uniform float boom_t = 99.0;
uniform float clear_t = 99.0;
uniform float drive = 0.0;
const vec3 GOO = vec3(0.13, 0.86, 0.04);
vec3 metal(vec3 base, vec2 d, float q) {                 // d: which way out; q: 0..1 how far
	float ny = d.y * q, nx = d.x * q, nz = sqrt(max(1.0 - q * q, 0.0));
	float ry = 2.0 * nz * ny - 0.2 * nx;
	return base * (0.10 + 0.55 * smoothstep(-0.5, 0.6, ry) * nz + 0.12 * smoothstep(0.5, 1.0, q) * step(ny, 0.0)) + (base + 0.12) * smoothstep(0.22, 0.02, abs(ry - 0.62)) * 0.75;
}
// one wall of pipes. a: how much of it is there
vec4 wall(vec2 p, float cell, float R, float no, float px, float front) {
	vec2 g = p / cell, i = floor(g), f = g - i - 0.5;
	float h = ihash(i + no * 71.0);
	px /= cell;
	float d, u; vec2 dir;
	if (h < 0.76) {                                       // two bends
		if (h < 0.38) f.x = -f.x;
		vec2 c = f.x + f.y > 0.0 ? vec2(0.5) : vec2(-0.5);
		vec2 q = f - c;
		float l = length(q);
		d = l - 0.5; dir = q / l * sign(d); u = atan(q.y, q.x) / 1.5708;
		if (h < 0.38) dir.x = -dir.x;
		d = abs(d);
	} else {                                              // one goes over the other
		bool up = h < 0.88;
		if ((abs(f.x) < R) == (abs(f.y) < R) ? up : abs(f.x) < R) { d = abs(f.x); dir = vec2(sign(f.x), 0.0); u = f.y + 0.5; }
		else { d = abs(f.y); dir = vec2(0.0, sign(f.y)); u = f.x + 0.5; }
	}
	u = fract(abs(u));
	float eb = 0.5 - max(abs(f.x), abs(f.y));             // how near the next tile
	float r = R + 0.035 * smoothstep(0.065, 0.055, eb);
	float a = smoothstep(px, -px, d - r);
	if (a <= 0.0) return vec4(0.0, 0.0, 0.0, smoothstep(r + 0.16, r, d) * 0.55);      // (its shadow on the next)
	float t = fract(h * 7.0 + (h < 0.76 ? step(0.0, f.x + f.y) * 0.37 : 0.0));
	vec3 base = t < 0.28 ? vec3(0.42, 0.19, 0.07) : (t < 0.52 ? vec3(0.44, 0.31, 0.10) : (t < 0.78 ? vec3(0.13, 0.22, 0.21) : vec3(0.10, 0.27, 0.20)));
	float rust = smoothstep(0.55, 0.80, vnoise(p * 1.7 + no * 9.0) * 0.7 + 0.3 * vnoise(p * 7.0));
	base = mix(base, vec3(0.20, 0.075, 0.025), rust * 0.7);
	vec3 c = metal(base, dir, clamp(d / r, 0.0, 1.0));
	c *= 1.0 - 0.6 * smoothstep(0.02 + px, 0.0, abs(eb - 0.066));
	if (fract(h * 23.0) < 0.42 && eb > 0.12 && d < R * 0.62) {      // glass in it
		float lv = 0.30 * R - 0.0;
		float w = clock * 0.7 + heat_t * 0.6;
		float n = vnoise(vec2(u * 5.0 - w * 2.0 + h * 50.0, d * 9.0)) * 0.6 + 0.4 * vnoise(vec2(u * 13.0 - w * 4.0, d * 14.0 + h * 9.0));
		float full = 0.42 + 0.16 * heat + front;
		vec3 g_ = GOO * (0.16 + 0.75 * n * full) + vec3(0.5, 0.7, 0.1) * smoothstep(0.62, 0.8, n) * 0.4 * full;
		float e = smoothstep(R * 0.62, R * 0.52, d);
		c = mix(vec3(0.34, 0.24, 0.09) * (0.5 + 0.8 * step(0.0, dir.y)), g_ * (1.0 + 1.6 * front) + vec3(0.5, 0.7, 0.55) * smoothstep(0.03, 0.0, abs(d - R * 0.3)) * step(0.2, dir.y - dir.x) * 0.5, e);
	}
	return vec4(c, 1.0) * vec4(1.0, 1.0, 1.0, a);
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);
	float px = fwidth(p.x) * 1.1;
	float r = length((p - vec2(0.0, 6.0)) * vec2(1.0, 1.2));
	float gush = clear_t < 1.6 ? exp(-pow((r - 5.0 - clear_t * 17.0) * 0.28, 2.0)) * smoothstep(1.6, 0.6, clear_t) : 0.0;
	gush = max(gush, boom_t < 3.0 ? smoothstep(5.0 + boom_t * 30.0, boom_t * 30.0, r) * smoothstep(3.0, 1.6, boom_t) : 0.0);
	float sh = boom_t < 1.2 ? sin(boom_t * 60.0) * 0.10 * exp(-boom_t * 4.0) : 0.0;
	vec3 c = mix(vec3(0.010, 0.026, 0.022), vec3(0.030, 0.058, 0.044), smoothstep(24.0, 0.0, p.y));
	vec4 w = wall(p * vec2(1.0) + vec2(3.7, 1.0), 1.85, 0.20, 3.0, px, gush);
	c = mix(c, w.a < 1.0 && w.r + w.g + w.b == 0.0 ? c * 0.4 : w.rgb * 0.42 + vec3(0.010, 0.030, 0.022), w.a);
	w = wall(p + vec2(0.9 + sh, 2.2), 3.3, 0.185, 5.0, px, gush);
	c = mix(c, w.rgb * 0.80, w.a);
	// steam between
	float t = clock * 0.10 + heat_t * 0.05;
	float st = ifbm(p * vec2(0.16, 0.12) + vec2(t * 0.5, -t * 2.0)) * 0.7 + 0.3 * ifbm(p * 0.5 + vec2(-t, -t * 4.0));
	float mist = smoothstep(0.42, 0.85, st) * (0.30 + 0.10 * heat + 0.35 * mood.x);
	c = mix(c, mix(vec3(0.10, 0.17, 0.13), vec3(0.26, 0.10, 0.04), mood.x), mist);
	// two lamps in cages, up on the sides
	for (int i = 0; i < 2; i++) {
		vec2 q = p - vec2(i == 0 ? -18.2 : 18.2, 21.0);
		c += vec3(1.0, 0.62, 0.22) * (0.30 / (1.0 + dot(q, q) * 0.10)) * (0.5 + 1.1 * dot(c, vec3(1.0))) * (0.85 + 0.15 * beat);
	}
	c += GOO * 0.10 * exp(-max(p.y + 1.0, 0.0) * 0.30) * (0.5 + 0.35 * heat + drive);          // from below
	// OVERDRIVE: it stands at the bottom and rises; a blast: it comes down over everything
	float lvl = -2.6 + 4.6 * drive + 0.25 * sin(p.x * 0.8 + clock * 1.7) + 0.15 * sin(p.x * 2.3 - clock * 2.4);
	float cur = boom_t < 3.4 ? boom_t : -1.0;
	float in_ = smoothstep(0.08, -0.08, p.y - lvl) * step(0.01, drive);
	float edge_ = exp(-abs(p.y - lvl) * 4.0) * step(0.01, drive);
	if (cur > 0.0) {
		float n = vnoise(vec2(p.x * 0.75, 3.0)) * 0.65 + 0.35 * vnoise(vec2(p.x * 2.6, 8.0));
		float low = 25.0 - cur * cur * (16.0 + 34.0 * n) - 3.0 * cur;
		float up = 25.0 - max(cur - 0.9 - 0.7 * (1.0 - n), 0.0) * 34.0;                      // and then it has run off
		float q = min(p.y - low, up - p.y);
		float s = smoothstep(-0.10, 0.10, q) * smoothstep(0.22, 0.42, n + 0.25 * smoothstep(1.0, 0.0, abs(p.y - low) * 0.4));
		in_ = max(in_, s);
		edge_ = max(edge_, exp(-abs(p.y - low) * 1.6) * smoothstep(0.22, 0.42, n));
	}
	if (in_ > 0.0) {
		float f = vnoise(vec2(p.x * 1.6, p.y * 0.35 + (cur > 0.0 ? cur * 5.0 : clock * 0.4))) * 0.6 + 0.4 * vnoise(vec2(p.x * 4.0, p.y * 0.8 + (cur > 0.0 ? cur * 11.0 : clock)));
		vec3 g = GOO * (0.22 + 0.85 * f) + vec3(0.7, 0.9, 0.25) * smoothstep(0.62, 0.72, f) * 0.55;
		c = mix(c, g + vec3(0.5, 0.8, 0.2) * edge_ * 0.6, in_ * 0.93);
	}
	ALBEDO = shown(c);
}
