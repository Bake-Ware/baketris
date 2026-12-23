shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// A clearing by a lake at night: a big sky with the whole band of stars in it and now and then a slow meteor, hills, firs, a tent with a lamp inside; the
// fire lights it all from the left. In OVERDRIVE the northern lights; a blast shakes stars down.
uniform float boom_t = 99.0;
uniform float drive = 0.0;
uniform float fire = 1.0;
float fir(vec2 p, float h, float w) {                     // a fir standing at 0,0
	float y = p.y / h; if (y < 0.0 || y > 1.0) return 1.0;
	float t = fract(y * 7.0 + 0.10 * sin(p.x * 9.0)), r = w * (1.02 - y) * (0.62 + 0.38 * (1.0 - t)) + 0.04;
	return min(abs(p.x) - r - 0.10 * sin(p.y * 13.0 + p.x * 7.0) * (1.0 - y), 9.0);
}
float stars(vec2 p, float s, float dens) {
	vec2 q = p * s, i = floor(q); float h = ihash(i); if (h > dens) return 0.0;
	vec2 o = 0.3 * vec2(sin(h * 900.0), cos(h * 700.0)); float r = length(q - i - 0.5 - o);
	return smoothstep(0.16, 0.0, r) * (0.55 + 0.45 * sin(clock * (0.8 + 2.0 * fract(h * 77.0)) + h * 500.0));
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);
	if (boom_t < 1.4) p += vec2(sin(boom_t * 61.0), cos(boom_t * 53.0)) * 0.08 * exp(-boom_t * 3.5);
	float px = fwidth(p.x) * 1.1;
	const float LAKE = 5.0, SHORE = 2.5;
	vec2 s = p; float mir = 0.0;
	if (p.y < LAKE) { mir = 1.0; s = vec2(p.x + 0.35 * (vnoise(vec2(p.x * 0.8, p.y * 7.0 - clock * 0.5)) - 0.5) * (LAKE - p.y + 0.5), 2.0 * LAKE - p.y + 1.0); }
	// the sky
	vec3 c = mix(vec3(0.075, 0.095, 0.17), vec3(0.006, 0.010, 0.036), smoothstep(5.0, 20.0, s.y));
	c += vec3(0.20, 0.085, 0.045) * exp(-max(s.y - 6.0, 0.0) * 0.38) * 0.8;
	float m = (s.y - 13.0 - s.x * 0.42) / 4.6, band = exp(-m * m * 1.6);
	float neb = vnoise(s * 0.35 + 3.0) * 0.55 + vnoise(s * 0.9) * 0.30 + vnoise(s * 2.3) * 0.15;
	c += mix(vec3(0.10, 0.13, 0.26), vec3(0.30, 0.19, 0.24), smoothstep(0.4, 0.75, neb)) * band * smoothstep(0.30, 0.75, neb) * 1.15;
	c *= 1.0 - 0.55 * band * smoothstep(0.55, 0.75, vnoise(s * vec2(0.55, 0.8) + 11.0)) * smoothstep(0.7, 0.0, abs(m));                 // dark lanes in it
	float st = stars(s, 1.3, 0.22) * 1.1 + stars(s + 7.0, 3.1, 0.16 + 0.22 * band) * 0.75 + stars(s + 3.0, 6.5, 0.10 + 0.50 * band) * 0.42;
	c += mix(vec3(1.0, 0.92, 0.80), vec3(0.75, 0.85, 1.0), vnoise(s * 2.0)) * st;
	// a meteor, slow; after a blast many
	for (int i = 0; i < 4; i++) {
		if (i > 0 && boom_t > 3.5) break;
		float f = float(i), T = i == 0 ? 17.0 : 2.3, w = i == 0 ? clock / T : (boom_t + f * 0.31) / T, k = fract(w), id = floor(w) + f * 9.0;
		float go = i == 0 ? k * 3.4 : k * 1.8; if (go > 1.0) continue;
		vec2 a = vec2(mix(-16.0, 8.0, ihash(vec2(id, 1.0))), mix(17.0, 24.0, ihash(vec2(id, 2.0)))), d = normalize(vec2(1.0, -0.42 - 0.2 * f));
		vec2 q = s - a - d * go * 19.0; float al = -dot(q, d), pe = abs(dot(q, vec2(-d.y, d.x)));
		c += (vec3(0.8, 0.95, 1.0) * smoothstep(0.16, 0.0, length(q)) * 1.4 + vec3(0.6, 0.8, 1.0) * smoothstep(0.09 * (1.0 - al / 5.5), 0.0, pe) * step(0.0, al) * smoothstep(5.5, 0.0, al)) * sin(go * 3.14159);
	}
	if (drive > 0.01) {                                        // the northern lights: curtains
		float x = s.x * 0.22 + 0.5 * sin(s.x * 0.13 + clock * 0.17 + heat_t * 0.04);
		for (int i = 0; i < 2; i++) { float f = float(i); float b = 11.5 + 3.2 * f + 1.9 * sin(x * (1.6 + 0.5 * f) + clock * 0.3 + f * 2.0), h = s.y - b;
			float ray = 0.45 + 0.75 * vnoise(vec2(s.x * 1.8 + 1.5 * sin(clock * 0.2), f * 5.0 + clock * 0.35));
			c += mix(vec3(0.10, 1.0, 0.48), vec3(0.55, 0.20, 0.95), smoothstep(0.0, 6.5, h)) * smoothstep(-0.5, 0.25, h) * exp(-max(h, 0.0) * 0.30) * ray * drive * (0.62 + 0.25 * beat); }
	}
	// hills, their snow; the far shore's firs
	float h1 = 9.4 + 2.1 * vnoise(vec2(s.x * 0.17, 1.0)) * 2.0 - 1.6 + 0.5 * vnoise(vec2(s.x * 0.9, 5.0));
	float e1 = s.y - h1; vec3 mt = mix(vec3(0.050, 0.060, 0.115), vec3(0.030, 0.034, 0.070), smoothstep(9.0, 5.0, s.y));
	mt = mix(mt, vec3(0.20, 0.23, 0.36), smoothstep(-1.5 - 0.9 * vnoise(s * vec2(2.2, 1.0)), -0.2, e1) * smoothstep(8.8, 10.3, s.y) * (0.45 + 0.55 * step(0.5, vnoise(vec2(s.x * 1.3 + s.y * 0.8, 3.0)))));
	c = mix(c, mt, smoothstep(px, -px, e1));
	float tx = s.x * 1.5, ti = floor(tx), th = 1.0 + 1.7 * ihash(vec2(ti, 9.0));
	float ln = min(fir(vec2((tx - ti - 0.5) / 1.5, s.y - 5.6), th + 0.9, 0.42), s.y - 6.4 - 0.4 * vnoise(vec2(s.x * 2.0, 2.0)));
	c = mix(c, vec3(0.012, 0.020, 0.030), smoothstep(px, -px, ln));
	if (mir > 0.5) {
		c = c * vec3(0.55, 0.66, 0.80) + vec3(0.004, 0.010, 0.020);
		c += vec3(1.0, 0.45, 0.12) * fire * 0.36 * exp(-abs(p.x + 13.5) * 0.35) * smoothstep(0.42, 0.75, vnoise(vec2(p.x * 1.1, p.y * 7.0 - clock * 0.6)));
		c *= 1.0 - 0.6 * smoothstep(0.22, 0.0, LAKE - p.y);
	}
	// the near trees, on both sides, taller than the picture
	for (int i = 0; i < 5; i++) {
		float f = float(i), x = i == 0 ? -19.6 : (i == 1 ? -9.6 : (i == 2 ? 19.8 : (i == 3 ? 10.0 : 5.8))), h = i == 0 ? 21.0 : (i == 1 ? 15.0 : (i == 2 ? 19.0 : (i == 3 ? 13.5 : 9.5)));
		vec2 q = p - vec2(x + 0.05 * (p.y - 2.0) * sin(clock * 0.7 + f) * 0.35, 2.2);
		float d = fir(q, h, 3.1);
		vec3 tr = vec3(0.012, 0.022, 0.024) + vec3(0.085, 0.040, 0.012) * fire * smoothstep(1.5, -1.0, q.x * (x < 0.0 ? 0.3 : 1.0)) * exp(-length(p - vec2(-13.5, 2.0)) * 0.11) * (0.4 + 1.0 * vnoise(q * vec2(5.0, 9.0))) * (0.5 + fract(q.y / h * 7.0));
		c = mix(c, tr, smoothstep(px, -px, d));
	}
	// the ground: grass, a path of light round the fire
	float gy = SHORE + 0.35 * vnoise(vec2(p.x * 0.5, 7.0)) + 0.35 * vnoise(vec2(p.x * 9.0, 2.0)) * step(0.4, vnoise(vec2(p.x * 1.1, 3.0)));
	if (p.y < gy) {
		float gl = exp(-length((p - vec2(-13.5, 0.2)) * vec2(0.55, 1.0)) * 0.42) * fire, gr = vnoise(p * vec2(14.0, 4.0)) * 0.6 + vnoise(p * 5.0) * 0.4;
		c = mix(vec3(0.014, 0.024, 0.018), vec3(0.030, 0.045, 0.022), gr);
		c += vec3(0.95, 0.42, 0.11) * gl * (0.35 + 0.75 * gr);
		c += vec3(0.75, 0.42, 0.13) * exp(-length((p - vec2(13.6, 1.0)) * vec2(0.4, 1.0)) * 0.9) * 0.22 * (0.5 + gr);
	}
	// the tent, a lamp in it
	vec2 t = p - vec2(13.9, 0.6);
	if (abs(t.x) < 6.0 && t.y > -0.5 && t.y < 7.0) {
		float w = 4.6 * (1.0 - t.y / 5.6) - 0.45 * sin(clamp(t.y / 5.6, 0.0, 1.0) * 3.1416), d = max(abs(t.x) - w, -t.y);
		float lamp = (0.82 + 0.06 * sin(clock * 3.1) + 0.10 * heat * beat) * (1.0 + 0.4 * drive);
		vec3 cl = mix(vec3(0.95, 0.40, 0.11), vec3(1.0, 0.72, 0.28), exp(-length(t - vec2(0.4, 1.5)) * 0.42)) * (0.22 + 1.0 * exp(-length(t - vec2(0.4, 1.7)) * 0.40)) * lamp;
		float sm = abs(t.x) - w * 0.52; cl *= 1.0 - 0.35 * smoothstep(0.05, 0.0, abs(sm)); cl *= 0.9 + 0.16 * vnoise(t * vec2(1.4, 0.6) + 2.0);
		float dr = max(abs(t.x + 0.1) - 0.95 * (1.0 - t.y / 4.2) * (t.y < 4.2 ? 1.0 : 0.0), -t.y); cl = mix(cl, vec3(1.0, 0.80, 0.42) * lamp * (0.65 + 0.3 * smoothstep(3.0, 0.5, t.y)), smoothstep(px, -px, dr)); cl *= 1.0 - 0.6 * smoothstep(0.07, 0.0, abs(dr));
		// somebody's shadow in it: two long ears, that move with the beat
		vec2 q = t - vec2(-0.75, 0.0); q.x += 0.10 * sin(clock * 1.2); float sh = min(length((q - vec2(0.0, 0.7)) * vec2(1.0, 0.8)) - 0.62, length(q - vec2(0.0, 1.65)) - 0.42);
		for (int k = -1; k <= 1; k += 2) { vec2 e = q - vec2(0.18 * float(k), 1.9); float an = 0.16 * float(k) + 0.10 * beat * min(heat, 1.5) * float(k); e = vec2(e.x * cos(an) - e.y * sin(an), e.x * sin(an) + e.y * cos(an)); sh = min(sh, length((e - vec2(0.0, 0.5)) * vec2(3.2, 1.0)) - 0.55); }
		cl *= 1.0 - 0.62 * smoothstep(0.12, -0.08, sh);
		c += vec3(1.0, 0.5, 0.15) * 0.16 * lamp * exp(-max(d, 0.0) * 0.9);
		c = mix(c, cl, smoothstep(px, -px, d));
		c = mix(c, vec3(0.30, 0.18, 0.08), smoothstep(px, -px, abs(abs(t.x) - w - (abs(t.x) - w) * 0.0 - 0.0) - 0.05) * step(0.0, t.y));
		float rp = abs(abs(t.x) - 4.6 - (3.2 - t.y) * 0.48) - 0.025; c = mix(c, vec3(0.42, 0.30, 0.18) * 0.6, smoothstep(px, -px, rp) * step(0.0, t.y) * step(t.y, 3.2));
	}
	c *= mix(vec3(1.0), vec3(1.25, 0.50, 0.42), mood.x * 0.5);
	ALBEDO = shown(c);
}
