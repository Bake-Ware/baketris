shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// The high road that comes out of the city at the right and sweeps past right under us, inked and wet, and the lights on it: long ribbons, white ones that come, red ones
// that go, several at once, longer and hotter with the energy.
uniform float power = 0.0;
uniform float drive = 0.0;
uniform float blast = 99.0;
float mid_y(float x) { float t = (x + 21.0) / 42.0; return 0.35 + 3.4 * t + 7.4 * t * t * t; }      // where it runs
float half_w(float x) { float t = clamp((x + 21.0) / 42.0, 0.0, 1.0); return mix(2.9, 0.62, pow(t, 0.72)); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);
	float px = fwidth(p.x) * 1.2, m = mid_y(p.x), w = half_w(p.x), v = (p.y - m) / w, t = (p.x + 21.0) / 42.0;
	float z = 1.0 / (1.06 - t * 0.86);                                                       // how far off it is here
	vec3 c = vec3(0.0); float a = 0.0;
	if (abs(v) < 1.9) {
		float gr = vnoise(vec2(z * 26.0, v * 5.0)), pud = smoothstep(0.42, 0.62, vnoise(vec2(z * 7.0, v * 1.6 + 3.0)));
		vec3 as_ = mix(vec3(0.060, 0.075, 0.095), vec3(0.020, 0.028, 0.040), pud) * (0.75 + 0.4 * gr);
		float dash = step(fract(z * 9.0), 0.45) * smoothstep(0.045, 0.02, abs(abs(v + 0.02) - 0.36)); as_ += vec3(0.16, 0.17, 0.16) * dash * (1.0 - pud * 0.6); as_ += vec3(0.20) * smoothstep(0.05, 0.02, abs(v + 0.02) - 0.012);
		// the lights
		vec3 lt = vec3(0.0), wetl = vec3(0.0);
		for (int k = 0; k < 6; k++) {
			float f = float(k), red_ = step(2.5, f), lane = red_ > 0.5 ? -0.16 - 0.27 * (f - 3.0) : 0.22 + 0.26 * f; float sd = ihash(vec2(f, 5.0));
			float sway = 0.045 * sin(z * 3.0 + clock * 0.7 + f * 2.0), dv = v - lane - sway;
			float s = z * (0.55 + 0.1 * sd) + (red_ > 0.5 ? -1.0 : 1.0) * (clock * (0.36 + 0.16 * sd) + heat_t * 0.10) + sd * 7.0; float n = floor(s), u = fract(s); if (red_ > 0.5) u = 1.0 - u;       // u: behind the head
			float L = 0.52 + 0.30 * power + 0.2 * drive, on_ = step(ihash(vec2(n, f + 20.0)), (red_ > 0.5 ? 0.80 : 0.42) + 0.20 * max(power, drive));
			float br = on_ * smoothstep(0.0, 0.015, u) * pow(max(1.0 - u / L, 0.0), 0.8);
			vec3 k3 = red_ > 0.5 ? vec3(1.0, 0.045, 0.030) : mix(vec3(1.0, 0.86, 0.66), vec3(1.0, 0.25, 0.14), drive * 0.8);
			float th = (0.030 + 0.012 * sin(f * 3.0)) * (red_ > 0.5 ? 1.7 : 0.7), core = smoothstep(th + px / w, th * 0.4, abs(abs(dv) - (red_ > 0.5 ? 0.062 : 0.045))), halo = exp(-abs(dv) * 13.0) * (red_ > 0.5 ? 1.0 : 0.45);
			lt += k3 * br * (core * (red_ > 0.5 ? 4.2 : 1.1) + halo * (red_ > 0.5 ? 1.1 : 0.4)); lt += vec3(1.0, 0.75, 0.6) * core * br * smoothstep(0.10, 0.0, u) * 1.2;
			wetl += k3 * br * exp(-abs(dv + 0.20) * 4.0) * (red_ > 0.5 ? 0.42 : 0.10);
		}
		float pw = 0.9 + 0.5 * power + 0.6 * drive; float edge = smoothstep(1.0 + px / w, 1.0, abs(v));
		// what stands in the wet: the sky's teal, the lights drawn long
		as_ += (vec3(0.05, 0.16, 0.17) * 0.5 + wetl * 1.1) * pud + wetl * 0.25; vec3 rd = as_ + lt * pw;
		// the wall along it: a lit top edge, posts, ink; and its side below
		float side = smoothstep(px / w, 0.0, abs(v + 1.28) - 0.28), post = step(0.86, fract(z * 6.0));
		vec3 wl = mix(vec3(0.05, 0.065, 0.085), vec3(0.018, 0.020, 0.030), post) + vec3(0.40, 0.03, 0.02) * smoothstep(-1.56, -1.05, v) * (0.35 + 0.5 * power + 0.3 * beat * drive);
		float far_ = smoothstep(1.02, 1.05, v) * smoothstep(1.16 + px / w, 1.16, v); c = rd; a = edge; c = mix(c, vec3(0.10, 0.13, 0.16) + lt * 0.2, far_); a = max(a, far_); c = mix(c, wl, side * (1.0 - edge)); a = max(a, side);
		float ink = max(smoothstep(0.050 + px / w, 0.03, abs(abs(v) - 1.0)), max(smoothstep(0.045 + px / w, 0.02, abs(v + 1.56)), smoothstep(0.035 + px / w, 0.015, abs(v - 1.17)))); c *= 1.0 - 0.95 * ink; a = max(a, ink);
		c += wetl * 0.35 * (1.0 - edge); a = max(a, clamp(dot(wetl, vec3(0.5)) * 0.35 * smoothstep(1.9, 1.1, abs(v)), 0.0, 0.6));                                                  // glow in the air above it
		c = mix(c, vec3(0.06, 0.16, 0.18), smoothstep(0.80, 1.0, t) * 0.45 * (1.0 - clamp(dot(lt, vec3(0.6)), 0.0, 1.0)));
		c += vec3(1.0, 0.9, 0.85) * (blast < 1.5 ? exp(-pow((t - blast * 0.9) * 9.0, 2.0)) * 0.7 : 0.0) * a;
	}
	// what carries it
	float u = p.y - m + 1.5 * w; if (u < 0.0 && a < 0.99) { float q = p.x + 14.8, q2 = p.x - 16.2; float d = min(abs(q) - 0.85 - 0.5 * smoothstep(-1.4, 0.0, u), abs(q2) - 0.45 - 0.3 * smoothstep(-0.9, 0.0, u)); float pl = smoothstep(px, -px, d); vec3 k = vec3(0.030, 0.038, 0.055) + vec3(0.22, 0.012, 0.012) * smoothstep(-3.5, 0.0, u) * step(q < 5.0 ? q : q2, -0.1); k *= 1.0 - 0.9 * smoothstep(0.12, 0.04, abs(d + 0.05)); c = mix(k, c, a); a = max(a, pl); }
	ALBEDO = shown(c); ALPHA = a;
}
