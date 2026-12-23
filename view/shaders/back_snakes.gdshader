shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// A courtyard at dusk: a tiled wall with pointed arches, through them domes against the last light; lamps of pierced brass that throw stars
// on everything; a floor of tiles.
uniform float boom_t = 99.0;
uniform float drive = 0.0;
float arch(vec2 p, float w, float h) {                          // < 0 inside a pointed arch, its foot at y 0
	p.x = abs(p.x);
	if (p.y < h) return max(p.x - w, -p.y);
	vec2 q = vec2(p.x + w * 0.55, p.y - h);
	return length(q) - w * 1.55;
}
float star8(vec2 p, float r) { vec2 a = abs(p); return min(max(a.x, a.y), (a.x + a.y) * 0.7071) - r; }
vec3 tiles(vec2 p, float px) {                                  // eight-pointed stars and what lies between them
	vec2 i = floor(p), f = p - i - 0.5;
	float d = star8(f, 0.34);
	float h = ihash(i);
	vec3 a = mix(vec3(0.02, 0.16, 0.24), vec3(0.03, 0.30, 0.30), h);
	vec3 c = mix(vec3(0.52, 0.17, 0.05), a, smoothstep(px, -px, d));
	c = mix(c, vec3(0.80, 0.52, 0.16), smoothstep(px, -px, star8(f, 0.13)));
	c = mix(c, vec3(0.72, 0.60, 0.42), smoothstep(px, 0.0, abs(d) - 0.022));
	return c * (0.8 + 0.35 * ihash(i + 9.0));
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);
	float px = fwidth(p.x) * 1.1;
	// sky, a thin moon, domes and towers
	vec3 sky = mix(vec3(1.0, 0.36, 0.10), vec3(0.16, 0.07, 0.24), smoothstep(5.0, 17.0, p.y));
	sky = mix(sky, vec3(0.015, 0.03, 0.10), smoothstep(13.0, 24.0, p.y));
	vec2 si = floor(p * 2.2); float sh = ihash(si);
	sky += vec3(0.9, 0.85, 0.7) * smoothstep(0.10, 0.02, length(fract(p * 2.2) - 0.5 - 0.3 * vec2(sin(sh * 40.0), cos(sh * 70.0)))) * step(0.80, sh) * smoothstep(11.0, 18.0, p.y) * (0.6 + 0.4 * sin(clock * 2.0 + sh * 50.0));
	vec2 mo = p - vec2(16.4, 17.6);
	sky = mix(sky, vec3(1.0, 0.92, 0.70), smoothstep(px, -px, max(length(mo) - 1.0, 0.85 - length(mo - vec2(0.45, 0.25)))));
	for (int k = 0; k < 2; k++) {
		float fk = float(k), s = 5.6 - 1.4 * fk;
		float i = floor(p.x / s + 0.37 * fk), x = (p.x / s + 0.37 * fk - i - 0.5) * s;
		float h = ihash(vec2(i, 40.0 + fk)), y0 = 6.8 + 2.6 * h - 1.6 * fk;
		float R = s * (0.20 + 0.10 * h);
		vec2 q = vec2(x, p.y - y0);
		float d = length(q * vec2(1.0, 0.92 - 0.10 * step(0.0, q.y))) - R;
		d = min(d, abs(x) - 0.5 * R * pow(clamp(1.0 - (q.y - R) / (1.1 * R), 0.0, 1.0), 2.0) * step(R * 0.8, q.y) + step(q.y, R * 0.8) * 9.0 + step(2.1 * R, q.y) * 9.0);
		d = min(d, max(abs(x) - R * 1.12, q.y + R * 0.2));
		float tw = max(abs(x - s * 0.40) - 0.22 - 0.12 * step(abs(fract((p.y - y0) * 0.42) - 0.5), 0.06), p.y - y0 - 3.2 - 2.0 * h);
		tw = min(tw, length((vec2(x - s * 0.40, p.y - y0 - 3.3 - 2.0 * h)) * vec2(1.0, 0.75)) - 0.34);
		vec3 far_ = mix(vec3(0.50, 0.14, 0.12), vec3(0.22, 0.06, 0.13), fk);
		sky = mix(sky, far_ + vec3(0.35, 0.14, 0.05) * smoothstep(-0.3, 0.8, -q.x / R + q.y * 0.2) * step(d, 0.0) * (1.0 - 0.5 * fk), smoothstep(px, -px, min(d, tw)));
	}
	// the wall
	float bay = 6.9, i = floor(p.x / bay + 0.5), x = p.x - i * bay;
	vec2 a = vec2(x, p.y - 2.2);
	float d = arch(a, 2.30, 8.2);
	float st = floor(p.y / 0.95);
	float br = ihash(vec2(floor(p.x / 1.9 + 0.5 * mod(st, 2.0)), st));
	vec3 wall_ = mix(vec3(0.42, 0.18, 0.075), vec3(0.58, 0.28, 0.115), br) * (0.75 + 0.35 * vnoise(p * vec2(2.0, 5.0)));
	wall_ *= 1.0 - 0.45 * smoothstep(0.05, 0.0, min(abs(fract(p.y / 0.95) - 0.02), 1.0)) ;
	float band = p.y - 17.4;
	if (abs(band) < 1.45) wall_ = mix(vec3(0.70, 0.44, 0.16), tiles(vec2(p.x, band) * 0.78 + vec2(0.0, 0.5), px * 0.78), step(abs(band), 1.28));
	if (p.y < 2.5) wall_ = mix(vec3(0.70, 0.44, 0.16), tiles(p * 0.62, px * 0.62), step(p.y, 2.32)) * 0.85;
	// round the arch: a moulding, a row of tiles
	wall_ = mix(wall_, tiles(vec2(atan(a.x, a.y - 8.0) * 3.2, d * 1.45 - 0.5), px * 1.45) * 0.95, step(0.35, d) * step(d, 1.02));
	wall_ = mix(wall_, vec3(0.74, 0.46, 0.17) * (0.6 + 0.6 * smoothstep(0.35, 0.0, d)), step(d, 0.35) + step(abs(d - 1.08), 0.07));
	vec3 c = mix(wall_ * vec3(0.46, 0.40, 0.48), sky * 0.50, smoothstep(px, -px, d));
	c *= mix(1.0, 0.55 + 0.45 * smoothstep(0.0, 0.9, -d), step(d, 0.0) * 0.6);
	// lamps, one in each arch, on a chain; they swing, more with the energy, and wildly after a blast
	float sway = 0.05 * sin(clock * 0.9 + i * 1.7) + 0.05 * heat * 0.33 * sin(clock * 1.8 + i) + (boom_t < 5.0 ? 0.55 * exp(-boom_t * 0.8) * sin(boom_t * 5.0 + i) : 0.0);
	vec2 o = vec2(x, p.y - 14.6);
	o = vec2(o.x * cos(sway) - o.y * sin(sway), o.x * sin(sway) + o.y * cos(sway));
	vec2 l = o - vec2(0.0, -3.0);
	float ln = max(length(l * vec2(1.0, 0.80)) - 0.80, abs(l.y) - 0.78);
	ln = min(ln, max(abs(l.x) - 0.42 * (1.35 - l.y), abs(l.y - 1.0) - 0.28));
	ln = min(ln, length(l + vec2(0.0, 1.0)) - 0.18);
	float ch = max(abs(o.x) - 0.045, abs(o.y + 0.9) - 0.95);
	float fl = 0.80 + 0.12 * sin(clock * 9.0 + i * 5.0) + 0.10 * sin(clock * 13.7 + i) + 0.22 * heat * beat * 0.5 + 0.35 * drive;
	vec3 warm = vec3(1.0, 0.56, 0.16);
	c = mix(c, vec3(0.16, 0.08, 0.03), smoothstep(px, -px, ch));
	float holes = smoothstep(0.30, 0.20, star8(fract(vec2(asin(clamp(l.x / 0.85, -1.0, 1.0)) * 1.5, l.y * 1.6)) - 0.5, 0.0));
	vec3 lm = mix(vec3(0.52, 0.20, 0.035) * fl * (0.5 + 0.9 * smoothstep(0.5, -0.5, l.x)), vec3(1.0, 0.80, 0.42) * 1.9 * fl + 0.15, holes);
	c = mix(c, lm, smoothstep(px, -px, ln));
	float r = length(l);
	c += warm * exp(-r * 0.42) * (0.46 + 3.6 * c) * fl * step(0.0, ln);
	// the stars it throws on the wall, turning with it
	float an = atan(l.y, l.x) + sway * 0.6 + clock * 0.03;
	vec2 pr = vec2(an * 3.18, log(max(r, 0.2)) * 2.6);
	float sp = smoothstep(0.20, 0.08, star8(fract(pr) - 0.5, 0.0)) * smoothstep(5.2, 1.4, r) * step(0.0, ln);
	c += warm * sp * 0.95 * fl * (0.35 + 0.65 * step(0.0, d));
	// the floor
	if (p.y < 0.4) {
		float z = 1.0 / (0.55 - (p.y - 0.4) * 0.20);
		vec2 q = vec2(p.x * z * 0.55, z * 3.6);
		vec3 f = tiles(q, fwidth(q.x) + fwidth(q.y) * 0.5) * vec3(0.9, 0.7, 0.6);
		c = f * (0.26 + 0.14 * smoothstep(0.4, -2.4, p.y)) + warm * 0.10 * fl * exp(-abs(x) * 0.5);
	}
	// dust and smoke of incense in the light
	float t = clock * 0.06 + heat_t * 0.03;
	float mi = ifbm(p * vec2(0.18, 0.10) + vec2(0.3 * sin(t * 2.0), -t * 2.0)) * 0.6 + 0.4 * ifbm(p * vec2(0.6, 0.3) + vec2(t, -t * 4.0));
	c = mix(c, vec3(0.75, 0.36, 0.20), smoothstep(0.45, 0.8, mi) * (0.10 + 0.05 * heat + 0.12 * drive));
	ALBEDO = shown(c * 0.92);
}
