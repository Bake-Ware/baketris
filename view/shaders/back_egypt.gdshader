shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "egypt.gdshaderinc"
// A chamber deep inside: a blue ceiling with yellow stars, walls painted in rows, signs in columns that light up one after the other when a row goes,
// two pillars like bound reeds, torches, sand that trickles from the joints. In OVERDRIVE light falls out of the coffin and all the signs burn.
uniform float boom_t = 99.0;
uniform float drive = 0.0;
uniform float lit = 0.0;            // how far down the signs burn (a clear)
uniform float torch = 1.0;
void ov(inout vec3 c, vec3 k, float d, float px) { c = mix(c, k, smoothstep(px, -px, d)); }
float bx(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);
	if (boom_t < 1.6) p += vec2(sin(boom_t * 61.0), cos(boom_t * 53.0)) * 0.12 * exp(-boom_t * 3.0);
	float px = fwidth(p.x) * 1.1, ax = abs(p.x);
	vec3 plaster = vec3(0.72, 0.50, 0.27), red = vec3(0.50, 0.105, 0.045), blue = vec3(0.045, 0.19, 0.34), green = vec3(0.07, 0.29, 0.20), ochre = vec3(0.88, 0.50, 0.12), ink = vec3(0.075, 0.040, 0.025);
	float age = vnoise(p * 0.9) * 0.5 + vnoise(p * 3.1) * 0.3 + vnoise(p * 9.0) * 0.2, glow = 0.0;
	vec3 c = plaster;
	if (p.y > 19.0) {                                              // the ceiling
		vec2 q = vec2(p.x * 0.85, (p.y - 19.0) * 0.95), i = floor(q), f = q - i - 0.5; float d = eg_sign(10, f * 1.05); c = blue * 0.65; float s = smoothstep(px * 1.2, -px * 1.2, d); c = mix(c, ochre, s); glow = s * (0.12 + 0.3 * step(0.85, ihash(i + floor(clock * 0.4))));
		if (p.y < 19.35) { c = red; } if (p.y < 19.10) c = ochre;
	} else if (p.y > 17.3) {                                       // knots of reeds under it, one beside the other
		vec2 q = vec2(p.x * 1.15, (p.y - 17.3) / 1.7), f = vec2(fract(q.x) - 0.5, q.y); float i = mod(floor(q.x), 3.0);
		float w = 0.30 * (0.45 + 0.75 * smoothstep(0.55, 1.0, f.y) + 0.35 * smoothstep(0.45, 0.0, f.y)); vec3 k = i < 0.5 ? blue : (i < 1.5 ? red : green); ov(c, ink, abs(f.x) - w - 0.05, px); ov(c, k * 1.25, abs(f.x) - w, px); ov(c, ochre, max(abs(f.x) - w, abs(f.y - 0.52) - 0.055), px);
	} else if (p.y > 16.9) c = fract(p.x * 1.6) < 0.5 ? blue : (fract(p.x * 1.6) < 0.75 ? ochre : red);
	else if (p.y > 3.6) {                                          // columns of signs between ruled lines, wide fields with animals
		float cw = 1.55, x = p.x / cw, i = floor(x), f = fract(x) - 0.5;
		bool field = ax > 9.3 && ax < 9.3 + 0.0;
		float y = p.y / 1.42, j = floor(y); vec2 q = vec2(f * 1.06, fract(y) - 0.5);
		int k = int(ihash(vec2(i, j)) * 11.99);
		float d = field ? 9.0 : eg_sign(k, q * 1.08);
		float h = ihash(vec2(i * 3.0, j + 40.0)); vec3 kc = h < 0.42 ? ink : (h < 0.62 ? blue : (h < 0.82 ? red : green));
		float s = smoothstep(px * 0.9, -px * 0.9, d * cw * 0.9);
		c = mix(c, kc, s * 0.92); c *= 1.0 - 0.18 * smoothstep(0.0, 0.05, d) * smoothstep(0.10, 0.05, d);
		c = mix(c, red * 0.9, smoothstep(0.472, 0.485, abs(f)));
		// lit from above down, in waves
		float on_ = smoothstep(0.0, 2.0, lit * 17.0 - (16.9 - p.y) - 1.5 * ihash(vec2(i, 2.0))) * smoothstep(1.6, 0.9, lit) * step(0.001, lit);
		glow = s * max(max(on_, drive * (0.55 + 0.45 * sin(clock * 2.2 + i * 1.7 + j * 0.9))), 0.55 * step(0.965, ihash(vec2(i, j) + floor(clock * 0.35))) * min(heat, 1.0));
	} else if (p.y > 3.0) { c = fract(p.x * 0.8 + 0.2) < 0.33 ? red : (fract(p.x * 0.8 + 0.2) < 0.66 ? ochre : blue); if (abs(p.y - 3.3) > 0.22) c = ink; }
	else if (p.y > 0.2) { c = mix(vec3(0.30, 0.135, 0.055), vec3(0.42, 0.205, 0.085), age); c *= 1.0 - 0.4 * smoothstep(0.485, 0.5, abs(fract(p.x * 0.24) - 0.5)); }      // a plain dado
	else {                                                        // flags, sand blown over them
		float z = 4.6 / (1.55 - p.y); vec2 q = vec2(p.x * z * 0.22, z * 3.0), f = abs(fract(q) - 0.5); c = mix(vec3(0.33, 0.19, 0.095), vec3(0.45, 0.27, 0.13), ihash(floor(q))) * (1.0 - 0.45 * smoothstep(0.46, 0.5, max(f.x, f.y)));
		float du = smoothstep(0.45, 0.65, vnoise(p * vec2(0.35, 1.1) + 3.0)); c = mix(c, vec3(0.78, 0.52, 0.26) * (0.85 + 0.2 * sin(p.x * 5.0 + p.y * 9.0 + vnoise(p) * 5.0)), du * 0.8);
	}
	// what time has done: flakes gone, stains, cracks
	if (p.y > 3.0) { float gone = smoothstep(0.60, 0.66, age); c = mix(c, vec3(0.50, 0.33, 0.18) * (0.75 + 0.5 * vnoise(p * 6.0)), gone * 0.9); glow *= 1.0 - gone; c *= 1.0 - 0.6 * smoothstep(0.018, 0.0, abs(vnoise(p * 0.55 + 20.0) - 0.5)) ; }
	c *= 0.74 + 0.42 * age;
	// the pillars
	for (int s = 0; s < 2; s++) {
		float x = p.x - (s == 0 ? -10.2 : 9.9), w = 1.35 + 0.22 * smoothstep(3.0, 9.0, p.y) - 0.12 * smoothstep(9.0, 14.0, p.y); if (abs(x) > 3.2) continue;
		if (p.y > 14.6) w = 1.45 + 1.15 * pow(clamp((p.y - 14.6) / 3.6, 0.0, 1.0), 1.5);
		if (p.y > 18.2) w = 1.7;
		float d = max(abs(x) - w, 0.3 - p.y); float u = asin(clamp(x / w, -1.0, 1.0)) / 1.5708;
		c *= 1.0 - 0.45 * smoothstep(0.9, 0.0, d);
		vec3 k = plaster * 0.95; float y = p.y;
		if (y > 18.2) k = ochre * 0.8;
		else if (y > 14.6) { float pe = abs(fract(u * 3.0) - 0.5); k = mix(green * 1.5, blue * 1.5, step(0.25, pe)); k = mix(k, ochre, smoothstep(0.05, 0.0, abs(pe - 0.25))); }
		else if (y > 13.6) k = fract(y * 3.0) < 0.5 ? red * 1.2 : ochre;
		else if (y > 3.4) { float b = fract(u * 2.5); k *= 0.72 + 0.40 * sin(b * 3.14159); float y2 = (y - 3.4) / 1.7, j = floor(y2); vec2 q = vec2(u * 0.95, fract(y2) - 0.5); if (abs(u) < 0.52) { float g = eg_sign(int(ihash(vec2(j, float(s) + 90.0)) * 11.99), q * 1.1); k = mix(plaster * 0.98, j - 2.0 * floor(j * 0.5) > 0.5 ? blue : red, smoothstep(px, -px, g)); float on_ = smoothstep(px, -px, g) * max(drive, smoothstep(0.0, 1.0, lit * 12.0 - (14.0 - y)) * smoothstep(1.6, 0.9, lit) * step(0.001, lit)); k += vec3(1.0, 0.62, 0.18) * on_ * 1.4; } }
		else k = y > 2.9 ? ochre : mix(green * 1.5, ochre, step(0.5, fract(u * 2.0 + 0.5 * abs(fract(y * 1.2) - 0.5))));
		k *= 0.30 + 0.95 * pow(max(1.0 - u * u, 0.0), 0.6) * (s == 0 ? 1.0 - 0.30 * u : 1.0 + 0.30 * u); k *= 0.85 + 0.3 * age;
		if (d < px) { c = mix(c, k, smoothstep(px, -px, d)); glow *= 1.0 - smoothstep(px, -px, d); }
	}
	// torchlight, in pools; the ceiling stays dark
	float fl = torch * (0.92 + 0.06 * sin(clock * 8.0) + 0.05 * sin(clock * 13.0 + 1.0)), fr = torch * (0.92 + 0.06 * sin(clock * 9.1 + 2.0) + 0.05 * sin(clock * 12.0));
	float L = 0.13 + 1.35 * fl * exp(-length((p - vec2(-12.6, 11.0)) * vec2(0.85, 0.72)) * 0.21) + 1.10 * fr * exp(-length((p - vec2(18.6, 11.5)) * vec2(0.85, 0.72)) * 0.21);
	c *= vec3(1.30, 0.93, 0.60) * L;
	c += vec3(1.0, 0.60, 0.16) * glow * 1.25;
	// light out of the coffin
	c += vec3(1.0, 0.72, 0.25) * drive * (exp(-abs(length((p - vec2(14.4, 6.5)) * vec2(1.0, 0.55)) - 2.0) * 0.38) * 0.40 + 0.22 * pow(max(cos(atan(p.y - 7.0, p.x - 14.4) * 9.0 + clock * 0.7), 0.0), 6.0) * exp(-length(p - vec2(14.4, 7.0)) * 0.09)) * (0.8 + 0.3 * beat);
	// sand that trickles
	for (int k = 0; k < 3; k++) { float f = float(k), x = k == 0 ? -7.2 : (k == 1 ? 12.0 : -17.8); float w = 0.05 + 0.10 * exp(-boom_t * 0.7), d = abs(p.x - x - 0.05 * sin(p.y * 2.0)) - w; float on_ = max(step(0.45, fract(clock * 0.045 + f * 0.37)), step(boom_t, 5.0)); if (p.y < 18.9 && p.y > 0.1) c = mix(c, vec3(0.90, 0.62, 0.32) * (0.35 + 0.8 * L), smoothstep(0.05, -0.05, d) * on_ * (0.45 + 0.4 * vnoise(vec2(p.x * 20.0, p.y * 1.6 + clock * 9.0)))); }
	c *= mix(vec3(1.0), vec3(1.2, 0.50, 0.35), mood.x * 0.5);
	ALBEDO = shown(c);
}
