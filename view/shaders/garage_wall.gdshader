shader_type spatial;
render_mode unshaded, fog_disabled;
#include "shown.gdshaderinc"
// The garage's back wall. Unshaded: the lamp that swings, the red beacon and a blast light it here, brick
// by brick (each has edges that catch them), for a fraction of what real lights on the whole screen cost.
// It keeps count: a chalk stroke for each four-line blast of this game, in fives.
#include "common.gdshaderinc"
global uniform vec4 boom_at;
global uniform vec4 boom_col;
uniform vec3 lamp = vec3(-9.8, 19.0, -2.0);
uniform float lamp_e = 1.0;
uniform float red_e = 0.0;
uniform float tally = 0.0;                // blasts
uniform float tally_new = 0.0;            // the last one just being drawn, 0..1
uniform vec4 tally_at = vec4(-17.5, 11.0, 1.0, 5.0);      // where they are written from, how big, how many fives a line
varying vec3 wp;
varying vec3 lp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lp = VERTEX + vec3(0.0, 10.0, -7.0); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)); }
void fragment() {
	vec2 w = lp.xy;
	vec2 p = w * vec2(0.55, 1.15);
	float row = floor(p.y);
	p.x += mod(row, 2.0) * 0.5;
	vec2 id = vec2(floor(p.x), row);
	vec2 f = fract(p);
	float j = vnoise(w * 2.2) * 0.55 + vnoise(w * 6.1 + 9.0) * 0.45;
	vec2 e = min(f, 1.0 - f) * vec2(1.82, 0.87);                 // how far from its edges, in blocks
	float m = min(e.x, e.y) + (j - 0.5) * 0.10;
	float br = smoothstep(0.035, 0.085, m);
	float h = hash21(id), h2 = hash21(id + 31.0);
	vec3 col = mix(vec3(0.150, 0.135, 0.120) * (0.5 + 0.7 * j), mix(vec3(0.19, 0.082, 0.052), vec3(0.33, 0.165, 0.100), h) * (0.62 + 0.75 * j), br);
	col = mix(col, vec3(0.05, 0.035, 0.03) * (0.6 + j), br * step(0.965, h2));                  // a few burnt ones
	float big = vnoise(w * 0.33 + 4.0) * 0.65 + vnoise(w * 0.9) * 0.35;
	col *= mix(0.40, 1.0, smoothstep(-2.0, 8.0, w.y + 5.0 * big));                            // soot from the floor up
	float drip = smoothstep(0.62, 0.86, vnoise(vec2(w.x * 1.7, w.y * 0.13)) * 0.7 + big * 0.35);
	col *= 1.0 - 0.55 * drip;
	float wear = smoothstep(0.30, 0.52, vnoise(w * 1.3 + 2.0) * 0.7 + j * 0.35);
	float stripe = step(abs(w.y - 6.0), 0.8) * wear;                                            // a painted stripe, worn through
	col = mix(col, mix(vec3(0.035), vec3(0.62, 0.40, 0.03), step(0.5, fract((w.x + w.y) * 0.35))), stripe * 0.85);
	// chalk
	if (tally > 0.0) {
		vec2 q = (w - tally_at.xy) / tally_at.z;
		vec2 g = vec2(floor(q.x / 1.75), floor(-q.y / 1.5));
		if (g.x >= 0.0 && g.x < tally_at.w && g.y >= 0.0) {
			float n = tally - (g.y * tally_at.w + g.x) * 5.0;
			vec2 r = vec2(q.x - g.x * 1.75, q.y + g.y * 1.5 + 1.0);
			float d = 9.0;
			for (float k = 0.0; k < 4.0; k++) {
				if (n > k) {
					float len = n > k + 1.0 ? 1.0 : tally_new;
					float o = hash21(g + k * 3.1) - 0.5;
					d = min(d, seg(r, vec2(0.15 + k * 0.28 + o * 0.07, 0.86), mix(vec2(0.15 + k * 0.28 + o * 0.07, 0.86), vec2(0.12 + k * 0.28 - o * 0.10, 0.02 + o * 0.12), len)));
				}
			}
			if (n > 4.0) d = min(d, seg(r, vec2(0.0, 0.22), mix(vec2(0.0, 0.22), vec2(1.2, 0.68), n > 5.0 ? 1.0 : tally_new)));
			float ch = smoothstep(0.065, 0.03, d + (j - 0.5) * 0.07) * (0.45 + 0.55 * step(0.32, vnoise(w * 11.0)));
			col = mix(col, vec3(0.80, 0.77, 0.70), ch * 0.8);
		}
	}
	// its edges' slopes, for the lights
	vec2 sl = vec2(smoothstep(0.13, 0.02, e.x) * (f.x < 0.5 ? -1.0 : 1.0), smoothstep(0.13, 0.02, e.y) * (f.y < 0.5 ? -1.0 : 1.0)) * br;
	vec3 n = normalize(vec3(sl * 1.1 + (vec2(j, vnoise(w * 3.3 + 5.0)) - 0.5) * 0.7 + (vec2(h, h2) - 0.5) * 0.25, 1.0));
	vec3 lit = vec3(0.62, 0.50, 0.42) * (0.8 + 0.35 * n.y);
	vec3 L = lamp - vec3(w, -7.0);
	float d2 = dot(L, L);
	lit += vec3(1.0, 0.62, 0.30) * lamp_e * 6.5 * max(dot(n, L) / sqrt(d2), 0.0) / (1.0 + d2 * 0.055) * (0.4 + 0.6 * smoothstep(2.0, -1.0, w.y - lamp.y));
	L = vec3(13.4, 17.2, -5.0) - vec3(w, -7.0);
	d2 = dot(L, L);
	lit += vec3(1.0, 0.12, 0.03) * red_e * 9.0 * max(dot(n, L) / sqrt(d2), 0.0) / (1.0 + d2 * 0.05);
	if (boom_at.w > 0.001) {
		L = boom_at.xyz - wp;
		d2 = dot(L, L);
		lit += boom_col.rgb * boom_at.w * 5.0 * max(dot(n, L) / sqrt(d2), 0.0) / (1.0 + d2 * 0.012);
	}
	col *= lit;
	col += vec3(1.0, 0.22, 0.04) * heat * 0.016 * (0.5 + beat) * (1.0 - br) * (0.4 + 2.0 * vnoise(vec2(w.x * 0.5, w.y * 0.35 - clock * 0.9)));   // OVERDRIVE: the joints begin to glow
	ALBEDO = col;
	ALBEDO = shown(ALBEDO);
}
