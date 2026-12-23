shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// A lagoon as the sun goes down, and over it the mountain. It smokes at rest; its rivers run the fuller the more goes on; four lines, or all
// out, and it goes up. A dolphin now and then.
uniform float erupt = 0.0;            // 0..1: a blast, or OVERDRIVE
uniform float bang = 0.0;             // a blast alone, just now
uniform float sink = 0.0;             // how far the evening has come (the level)
const vec2 TOP = vec2(1.45, 0.46);
const float HOR = -0.27;

float cone(float x) {                                                 // the mountain's outline
	float d = abs(x - TOP.x);
	float y = 0.93 / (1.0 + pow(d / 0.36, 1.40)) - 0.085;
	y += (vnoise(vec2(x * 7.0, 2.0)) - 0.5) * 0.050 * smoothstep(0.05, 0.4, d) + (vnoise(vec2(x * 19.0, 5.0)) - 0.5) * 0.018;
	return HOR + min(y, 0.715 + 0.10 * (vnoise(vec2(x * 24.0, 9.0)) - 0.5) + 0.13 * d);
}
float dolphin(vec2 p) {                                                // along x, about 1 long, bent
	p.y += 0.55 * p.x * p.x;
	float s = p.x + 0.5;
	float w = 0.115 * pow(max(s, 0.0), 0.7) * (1.35 - s) * 1.55;
	float d = s > 0.0 && s < 1.0 ? smoothstep(w + 0.006, w - 0.006, abs(p.y)) : 0.0;
	d = max(d, step(0.96, s) * step(s, 1.13) * smoothstep(0.034, 0.022, abs(p.y + 0.01)));
	vec2 f = p - vec2(-0.02, 0.09);
	d = max(d, step(0.0, f.y) * step(f.y, 0.13) * step(-0.06 - f.y * 0.4 , f.x) * step(f.x, 0.11 - f.y * 1.2));
	vec2 t = p - vec2(-0.5, 0.0);
	d = max(d, step(t.x, 0.05) * step(-0.17, t.x) * step(abs(abs(t.y) - 0.0 + t.x * 0.75), 0.034));
	return d;
}
void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec2 sun = vec2(-1.33, HOR + 0.27 - 0.34 * sink);
	float y = q.y - HOR;
	// the sky: gold where the sun is, rose over it, blue green at the top where the day still is
	float ds = length((q - sun) * vec2(0.75, 1.0));
	vec3 sky = mix(vec3(0.86, 0.27, 0.06), vec3(0.34, 0.065, 0.12), smoothstep(0.0, 0.42, y));
	sky = mix(sky, vec3(0.030, 0.050, 0.17), smoothstep(0.22, 0.98, y + 0.10 * q.x));
	sky = mix(sky, sky * vec3(0.46, 0.36, 0.70), sink * 0.8);
	sky += vec3(1.0, 0.50, 0.12) * exp(-ds * 3.0) * 0.70 * (1.0 - 0.4 * sink);
	float glow = exp(-length((q - TOP - vec2(0.0, 0.25)) * vec2(1.0, 0.8)) * 2.4);
	float lit = 0.10 + 0.16 * heat + 0.05 * beat * heat + 0.35 * mood.x + 1.0 * erupt + 1.2 * bang;
	sky = mix(sky, sky * vec3(0.42, 0.13, 0.12), clamp(erupt * 0.85 + mood.x * 0.45, 0.0, 0.9));
	// clouds in banks, lit from under
	vec2 cp = vec2(q.x * 1.25 + clock * 0.006, y * 4.2);
	float cl = ifbm(cp * 1.5 + 3.0), cl2 = ifbm(cp * 1.5 + 3.0 + vec2(-0.05, -0.22));
	float cv = smoothstep(0.50, 0.70, cl + 0.10 * sin(y * 9.0)) * smoothstep(0.04, 0.25, y);
	vec3 cc = mix(vec3(0.10, 0.035, 0.10), vec3(0.85, 0.27, 0.10), clamp((cl2 - cl) * 5.0 + 0.45, 0.0, 1.0)) * (1.0 - 0.35 * sink);
	cc += vec3(1.0, 0.25, 0.05) * glow * lit * 0.8;
	sky = mix(sky, cc, cv * 0.72);
	// the sun itself
	sky = mix(sky, vec3(1.7, 1.0, 0.36), smoothstep(0.215, 0.205, length(q - sun)) * (1.0 - cv * 0.55));
	sky += vec3(1.0, 0.13, 0.015) * glow * lit * 0.75;
	vec3 c = sky;
	// its plume: rolls up out of the crater and leans off with the wind
	vec2 e = q - TOP + vec2(0.0, 0.05);
	if (e.y > -0.08 && abs(e.x) < 1.6) {
		float T = clock * 0.10 + heat_t * 0.03;
		float big = 1.0 + 0.8 * mood.x + 0.9 * erupt;
		float mid = -0.42 * e.y * e.y - 0.10 * e.y + 0.05 * sin(e.y * 7.0 - clock * 0.5);
		float w = (0.060 + 0.33 * pow(max(e.y, 0.0), 0.75)) * big;
		vec2 u = vec2((e.x - mid) / w, 0.0);
		vec2 np = vec2((e.x - mid) * 4.5, e.y * 4.5 - T * 9.0);
		float n = ifbm(np), n2 = ifbm(np + vec2(0.16, -0.24));
		float dn = smoothstep(1.0, 0.25, abs(u.x) + (0.5 - n) * 1.3) * smoothstep(-0.05, 0.03, e.y) * smoothstep(1.35, 0.35, e.y);
		vec3 sm = mix(vec3(0.030, 0.018, 0.030), vec3(0.42, 0.15, 0.09), clamp((n - n2) * 3.2 + 0.40, 0.0, 1.0));
		sm = mix(sm, sm * 0.45, clamp(erupt + mood.x, 0.0, 1.0) * 0.6);
		sm += vec3(1.0, 0.17, 0.015) * exp(-max(e.y, 0.0) * 3.4) * (0.30 + 1.3 * lit) * (0.35 + n);
		c = mix(c, sm, dn * (0.86 + 0.14 * erupt));
		// lightning in it
		float bl = step(0.90, ihash(vec2(floor(clock * 7.0), 3.0))) * erupt;
		float lx = e.x - mid - (vnoise(vec2(e.y * 9.0, floor(clock * 7.0))) - 0.5) * 0.30;
		c += vec3(0.8, 0.75, 1.0) * bl * smoothstep(0.010, 0.0, abs(lx)) * smoothstep(0.05, 0.2, e.y) * smoothstep(0.75, 0.5, e.y) * 1.2;
	}
	// a smaller island, far off
	float il = HOR + 0.13 * exp(-pow((q.x + 0.62) * 3.4, 2.0)) + 0.07 * exp(-pow((q.x + 0.25) * 5.0, 2.0)) + 0.01 * vnoise(vec2(q.x * 40.0, 1.0));
	if (q.y < il) c = mix(vec3(0.07, 0.025, 0.06), sky, 0.25);
	// the mountain
	float top = cone(q.x);
	if (q.y < top) {
		float d = q.x - TOP.x, up = (q.y - HOR) / 0.73;
		// gullies run down from the top, fanning out
		float an = d / (0.14 + 1.05 - up);
		float r1 = vnoise(vec2(an * 15.0, up * 2.2 + 3.0)), r2 = vnoise(vec2(an * 34.0 + 9.0, up * 4.0));
		float rel = vnoise(vec2(an * 15.0 + 0.45, up * 2.2 + 3.0)) - r1;                    // lit from the sun's side
		vec3 rock = mix(vec3(0.018, 0.009, 0.018), vec3(0.24, 0.085, 0.050), clamp(0.42 + rel * 1.9 - d * 0.55 + 0.25 * (r2 - 0.5), 0.0, 1.0));
		vec3 green = mix(vec3(0.004, 0.020, 0.018), vec3(0.075, 0.115, 0.030), clamp(0.38 + rel * 2.2 - d * 0.50 + 0.6 * (vnoise(q * 46.0) - 0.5), 0.0, 1.0));
		c = mix(green, rock, smoothstep(0.26, 0.52, up + 0.22 * (r1 - 0.5)));
		c = mix(c, vec3(0.60, 0.17, 0.09), 0.20 * smoothstep(0.4, 0.0, up));                       // the air between
		c *= 1.0 - 0.30 * sink;
		// rivers
		float full = 0.20 + 0.30 * heat + 0.5 * erupt + 0.4 * mood.x;
		float river = 0.0;
		for (int i = 0; i < 4; i++) {
			float fi = float(i);
			float x0 = (fi - 1.4) * 0.040, dn = 1.0 - up;
			float x = x0 + (fi - 1.35) * 0.34 * dn * dn + 0.05 * sin(up * 11.0 + fi * 2.0) * dn + 0.020 * sin(up * 29.0 + fi);
			float reach = fi == 1.0 ? 1.3 : 0.30 + 0.30 * full + 0.10 * fi;
			float w = (0.006 + 0.016 * full) * (0.8 + 0.7 * dn);
			river = max(river, smoothstep(w, w * 0.25, abs(d - x)) * smoothstep(reach, reach - 0.10, dn));
			c += vec3(1.0, 0.10, 0.01) * exp(-abs(d - x) * 30.0) * smoothstep(reach + 0.1, reach - 0.1, dn) * 0.28 * full;
		}
		float fl = 0.70 + 0.5 * inoise(vec2(d * 60.0, up * 26.0 + clock * 2.2 + heat_t * 0.8));
		c = mix(c, mix(vec3(1.0, 0.075, 0.004), vec3(1.0, 0.42, 0.06), smoothstep(0.4, 1.0, river * fl)) * (1.0 + 0.5 * fl), smoothstep(0.1, 0.6, river) * clamp(0.55 + full * 0.5, 0.0, 1.0));
		c += vec3(1.0, 0.24, 0.03) * exp(-(top - q.y) * 26.0) * smoothstep(0.17, 0.05, abs(d)) * (0.5 + lit);          // the crater's lip
	}
	// the fountain: stones on their way, each with its trail
	if (erupt + bang > 0.01 && abs(e.x) < 1.3 && e.y > -0.75) {
		float s = clamp(erupt + bang, 0.0, 1.2);
		float w = 0.045 + 0.24 * max(e.y, 0.0);
		float n = inoise(vec2(e.x * 26.0, e.y * 9.0 - clock * 6.0));
		float hgt = 0.80 * s * (0.80 + 0.25 * vnoise(vec2(clock * 3.0, 1.0)));
		c += mix(vec3(1.0, 0.10, 0.01), vec3(1.0, 0.55, 0.12), smoothstep(w, 0.0, abs(e.x))) * smoothstep(w, w * 0.1, abs(e.x) + 0.05 * (n - 0.5)) * smoothstep(-0.03, 0.02, e.y) * smoothstep(hgt, hgt * 0.35, e.y + 0.12 * n) * 1.5 * min(s, 1.0);
		for (int i = 0; i < 16; i++) {
			float fi = float(i);
			float u = clock * (0.42 + 0.13 * fract(fi * 0.37)) + fi * 0.381, id = floor(u), t = (u - id) * 2.3;
			float h = ihash(vec2(id, fi)), h2 = ihash(vec2(fi, id + 7.0));
			vec2 v = vec2((h - 0.5) * 1.25, 0.85 + 0.75 * h2) * (0.75 + 0.35 * s);
			vec2 at = v * t - vec2(0.0, 0.72 * t * t);
			vec2 dv = normalize(v - vec2(0.0, 1.44 * t));
			vec2 r = e - at;
			float al = dot(r, dv), ac = dot(r, vec2(-dv.y, dv.x));
			float len = 0.15;
			float k = smoothstep(0.019 + 0.012 * h, 0.0, length(vec2(max(-al - len, 0.0) + max(al, 0.0), ac * (1.0 - al * 4.0 * step(al, 0.0)))));
			c += mix(vec3(1.0, 0.09, 0.005), vec3(1.0, 0.60, 0.16), smoothstep(-len, 0.0, al)) * k * step(al, 0.018) * step(h, 0.35 + 0.65 * s) * 1.5;
		}
	}
	if (y < 0.0) {
		// the sea: the sky lying in it, the sun's road, the mountain's fire
		float d = 0.055 / (-y + 0.015);
		float wv = inoise(vec2(q.x * 7.0 * d + clock * 0.25, d * 11.0 - clock * 0.9)), wv2 = inoise(vec2(q.x * 15.0 * d - clock * 0.4, d * 23.0 - clock * 1.3));
		float r = wv * 0.6 + wv2 * 0.4;
		vec3 deep = mix(vec3(0.42, 0.11, 0.075), vec3(0.008, 0.115, 0.15), smoothstep(0.0, 0.26, -y));
		c = deep * (0.66 + 0.62 * r) * (1.0 - 0.45 * sink) * (1.0 - 0.35 * erupt);
		float road = smoothstep(0.30 + 0.5 * (-y), 0.0, abs(q.x - sun.x + (r - 0.5) * 0.25));
		c += vec3(1.0, 0.48, 0.12) * road * smoothstep(0.42, 0.62, r) * (0.95 - 0.35 * sink);
		float fire = smoothstep(0.42, 0.0, abs(q.x - TOP.x + 0.05 + (r - 0.5) * 0.4));
		c += vec3(1.0, 0.22, 0.04) * fire * smoothstep(0.44, 0.66, r) * (0.12 + lit) * 0.9;
		c += vec3(1.0, 0.70, 0.5) * smoothstep(0.007, 0.0, -y) * 0.35;
	}
	// a dolphin leaps in the sun's road
	float dt = mod(clock, 7.0) / 1.7 - 0.35;
	if (dt > 0.0 && dt < 1.0) {
		float n = floor(clock / 7.0);
		vec2 at = vec2(-1.62 + 0.36 * dt + 0.25 * ihash(vec2(n, 2.0)), HOR - 0.11 + 0.62 * dt * (1.0 - dt));
		float a = atan(0.62 * (1.0 - 2.0 * dt), 0.36) * 0.85;
		vec2 r = (q - at) / 0.20;
		r = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * r;
		float k = dolphin(r) * step(HOR - 0.115, q.y);
		c = mix(c, mix(vec3(0.035, 0.05, 0.10), vec3(0.30, 0.20, 0.24), smoothstep(-0.02, 0.10, r.y)), k);
		vec2 sp = q - vec2(dt < 0.5 ? -1.62 + 0.25 * ihash(vec2(n, 2.0)) : -1.26 + 0.25 * ihash(vec2(n, 2.0)), HOR - 0.115);
		float st = dt < 0.5 ? dt * 3.0 : (1.0 - dt) * 3.0;
		c += vec3(1.0, 0.85, 0.7) * smoothstep(0.62, 0.8, vnoise(sp * 90.0)) * smoothstep(0.09, 0.02, length(sp * vec2(0.8, 1.4))) * smoothstep(1.0, 0.3, st) * step(0.0, sp.y);
	}
	// birds going home
	for (int i = 0; i < 5; i++) {
		float fi = float(i);
		vec2 at = vec2(mod(clock * 0.035 + fi * 0.055 + 0.3 * step(2.5, fi), 4.2) - 2.1, 0.62 + 0.05 * sin(fi * 2.0) + 0.02 * sin(clock * 0.7 + fi) - 0.03 * abs(fi - 2.0));
		vec2 r = (q - at) / 0.036;
		float fp = 0.35 + 0.45 * sin(clock * 5.0 + fi * 1.7);
		c = mix(c, vec3(0.09, 0.05, 0.10), step(abs(r.x), 1.0) * smoothstep(0.17, 0.08, abs(r.y - fp * abs(r.x) + 0.5 * r.x * r.x * fp)) * 0.9);
	}
	ALBEDO = shown(max(c, 0.0));
}
