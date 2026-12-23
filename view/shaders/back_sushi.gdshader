shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// The bar's back wall: sliding screens of paper with the evening behind them, and what goes by out there thrown on them as shadows.
// Bamboo; all out, carp as long as the room swim through the light.
uniform float drive = 0.0;
uniform float boom = 0.0;

float box(vec2 p, vec2 b) { vec2 q = abs(p) - b; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0); }

// a carp from above, its head at +x, about 2 long: how dark its shadow is
float carp(vec2 p, float t) {
	if (abs(p.x) > 1.45 || abs(p.y) > 0.75) return 0.0;
	float s = (1.0 - p.x) * 0.5;                                    // 0 the nose, 1 the tail
	p.y -= 0.16 * s * s * sin(t - s * 4.2) + 0.02 * sin(t);
	float w = 0.27 * sqrt(max(s, 0.0)) * (1.0 - 0.86 * smoothstep(0.15, 0.98, s)) * 1.45;
	float d = s > 0.0 && s < 1.02 ? smoothstep(w, w - 0.035, abs(p.y)) : 0.0;
	vec2 f = vec2(p.x + 1.0, p.y);                                    // the tail, a fan with a notch
	float fa = -f.x;
	d = max(d, 0.75 * step(0.0, fa) * smoothstep(0.06 + fa * 0.85, fa * 0.85, abs(f.y - 0.1 * sin(t - 4.6) * fa)) * smoothstep(0.42 + abs(f.y) * 0.35, 0.36 + abs(f.y) * 0.35, fa) * smoothstep(-0.12, 0.05, fa - 0.05 + abs(f.y)));
	for (int k = 0; k < 2; k++) {                                       // four fins
		float x = k == 0 ? 0.42 : -0.22, z = k == 0 ? 0.30 : 0.18;
		vec2 q = vec2(p.x - x, abs(p.y) - (k == 0 ? 0.20 : 0.12));
		float a = 0.9 + 0.22 * sin(t * 0.7 + float(k));
		q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * vec2(-q.x, q.y);
		d = max(d, 0.7 * smoothstep(1.0, 0.86, length((q - vec2(z * 0.7, 0.0)) / vec2(z, z * 0.42))));
	}
	return d;
}
// bamboo: a cane and its leaves
float cane(vec2 p, float x, float w, float sd) {
	p.x -= x + 0.045 * sin(clock * 0.5 + sd * 3.0 + p.y * 0.9) * (p.y + 1.0) + 0.05 * sin(boom * 22.0) * boom;
	float d = smoothstep(w, w * 0.6, abs(p.x)) * (1.0 - 0.75 * smoothstep(0.012, 0.004, abs(fract(p.y * 2.3 + sd) - 0.5) / 2.3));
	float y = p.y * 2.3 + sd - 0.5, id = floor(y + 0.5);
	for (int k = 0; k < 5; k++) {
		float fk = float(k), h = ihash(vec2(id + 9.0, fk + sd * 7.0));
		vec2 q = p - vec2(0.0, (id - sd + 0.5) / 2.3);
		float s = k % 2 == 0 ? 1.0 : -1.0;
		float a = s * (0.5 + 1.1 * h) - 1.57 + 0.08 * sin(clock * 1.3 + fk + id);
		vec2 e = vec2(cos(a), sin(a));
		vec2 l = vec2(dot(q, e), dot(q, vec2(-e.y, e.x))) - vec2(0.03 + 0.10 * fract(h * 7.0), 0.0);
		float L = 0.24 + 0.14 * fract(h * 13.0);
		d = max(d, step(0.0, l.x) * step(l.x, L) * smoothstep(0.006, 0.0, abs(l.y) - 0.034 * sin(3.14 * pow(clamp(l.x / L, 0.0, 1.0), 0.6))) * step(0.25, h));
	}
	return d;
}
void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c;
	float grain = vnoise(vec2(q.x * 60.0, q.y * 2.2)) * 0.5 + vnoise(vec2(q.x * 160.0, q.y * 5.0)) * 0.5;
	vec3 wood = mix(vec3(0.060, 0.026, 0.016), vec3(0.140, 0.064, 0.034), grain);
	float low = -0.36;
	// the panels: four across each side, twelve panes each
	float W = 0.56;
	float px = q.x / W, pi_ = floor(px);
	vec2 pn_ = vec2((px - pi_ - 0.5) * W, q.y - 0.32);
	float frame = box(pn_, vec2(W * 0.5 - 0.022, 0.62));
	if (q.y > low) {
		// the light behind: a lamp in the garden, the last of the day over it
		float lamp = exp(-dot((q - vec2(-1.35, -0.05)) * vec2(1.0, 0.9), (q - vec2(-1.35, -0.05)) * vec2(1.0, 0.9)) * 2.2) + exp(-dot(q - vec2(1.42, 0.25), q - vec2(1.42, 0.25)) * 2.0);
		vec3 day = mix(vec3(0.34, 0.40, 0.62), vec3(0.13, 0.20, 0.46), smoothstep(-0.2, 1.0, q.y));    // (blue: so that what is warm is the counter and the stack)
		day = mix(day, vec3(0.32, 0.26, 0.55), mood.y * 0.7);
		day = mix(day, vec3(1.0, 0.16, 0.06), mood.x * 0.65);
		vec3 lit = (day * (0.34 + 0.12 * lamp) + vec3(0.80, 0.42, 0.18) * 0.34 * lamp * lamp) * (1.0 + 0.10 * heat + 0.12 * beat * heat * 0.5 + 0.5 * mood.w + 0.6 * boom);
		lit = mix(lit, mix(vec3(0.95, 0.10, 0.015), vec3(1.0, 0.50, 0.08), lamp) * (0.42 + 0.55 * lamp + 0.18 * beat), drive * 0.92);
		// shadows: they are sharper the nearer they stand to the paper
		float sh = 0.0;
		float ax = abs(q.x);
		if (ax > 0.45) {
			float sd = q.x < 0.0 ? 0.0 : 5.0;
			sh = max(cane(vec2(ax, q.y), 1.52, 0.022, 1.3 + sd), max(cane(vec2(ax, q.y), 1.02, 0.016, 2.7 + sd) * 0.7, cane(vec2(ax, q.y), 1.27, 0.013, 4.1 + sd) * 0.55));
			sh *= 1.0 - 0.65 * drive;
		}
		if (drive > 0.01) {
			float T = clock * 0.55 + heat_t * 0.12;                         // five of them, round and round the well
			for (int i = 0; i < 5; i++) {
				float a = T + 1.2566 * float(i) + 0.4;
				vec2 at = vec2(1.40 * cos(a), 0.40 + 0.40 * sin(a));
				vec2 dir = normalize(vec2(-1.40 * sin(a), 0.40 * cos(a)));
				vec2 r = q - at;
				r = vec2(dot(r, dir), dot(r, vec2(-dir.y, dir.x)));
				sh = max(sh, carp(r / 0.40, clock * 6.0 + heat_t * 0.8 + float(i) * 2.0) * drive);
			}
		}
		vec3 paper = lit * (0.90 + 0.14 * vnoise(q * vec2(30.0, 24.0)) + 0.06 * vnoise(q * 90.0));
		paper = mix(paper, paper * vec3(0.20, 0.13, 0.17), sh * 0.94);
		// the lattice, thin, and the shadow of it
		vec2 g = abs(fract(vec2(pn_.x / 0.172, pn_.y / 0.207) + 0.5) - 0.5) * vec2(0.172, 0.207);
		float bar = min(g.x, g.y);
		c = mix(wood * 1.3, paper, smoothstep(0.004, 0.0065, bar));
		c *= 0.80 + 0.20 * smoothstep(0.006, 0.030, bar);
		float in_ = smoothstep(0.0, -0.004, frame);
		c = mix(wood * (1.5 + 0.4 * lamp), c, in_);
		c *= 1.0 - 0.45 * smoothstep(0.03, 0.0, abs(px - floor(px + 0.5)) * W - 0.0);
		if (q.y > 0.98) c = wood * 0.9 * (0.7 + 0.5 * smoothstep(1.0, 0.98, q.y));
	} else {
		// a wainscot of boards, and a shelf of cups before it
		float b = q.x / 0.155, i = floor(b);
		c = wood * (0.72 + 0.5 * ihash(vec2(i, 3.0))) * (1.0 - 0.6 * smoothstep(0.06, 0.0, abs(fract(b) - 0.5) - 0.44));
		c *= 1.0 - 0.7 * smoothstep(low - 0.0, low - 0.08, q.y) * smoothstep(low - 0.35, low - 0.08, q.y);
		c = mix(c, wood * 2.4, smoothstep(0.030, 0.026, abs(q.y - low + 0.022)));
	}
	// cups on the ledge, no two glazes the same
	float cx = q.x / 0.125, ci = floor(cx);
	vec2 e = vec2((fract(cx) - 0.5) * 0.125, q.y - low);
	float h = ihash(vec2(ci, 11.0));
	if (h > 0.30 && e.y > 0.0) {
		float H = 0.075 + 0.05 * fract(h * 9.0), R = 0.034 + 0.012 * fract(h * 5.0);
		if (e.y < H && abs(e.x) < R * (0.86 + 0.14 * smoothstep(0.0, 0.03, e.y))) {
			float u = e.x / R;
			vec3 gl = mix(mix(vec3(0.05, 0.10, 0.14), vec3(0.32, 0.22, 0.13), fract(h * 23.0)), vec3(0.50, 0.46, 0.38), step(0.7, fract(h * 31.0)));
			gl = mix(gl, gl * 0.35 + vec3(0.02, 0.05, 0.10), smoothstep(0.5, 0.45, e.y / H + 0.08 * sin(u * 6.0 + h * 40.0)) * step(0.4, fract(h * 47.0)));
			c = gl * (0.35 + 0.75 * sqrt(max(1.0 - u * u, 0.0)) * (0.7 - 0.4 * u));
			c += vec3(1.0, 0.8, 0.6) * 0.35 * smoothstep(0.10, 0.0, abs(u + 0.45)) * step(0.2, e.y / H);
		}
	}
	c *= 0.95;
	ALBEDO = shown(c);
}
