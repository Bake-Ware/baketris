shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// A pharmacy at night, seen from behind its counter: tiled wall, dark wood, rows of drawers with little brass plates, a green lamp outside
// that comes through the frosted window. A blast fills it all with fizz from below.
uniform float boom_t = 99.0;
uniform float drive = 0.0;
float box(vec2 p, vec2 b) { vec2 d = abs(p) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);          // as in the world, at the well's depth
	vec3 c;
	float px = fwidth(p.x) * 1.2;
	// the wall: long glazed tiles
	vec2 t = p / vec2(2.05, 1.02);
	t.x += 0.5 * mod(floor(t.y), 2.0);
	vec2 ti = floor(t), tf = t - ti - 0.5;
	float th = ihash(ti);
	float gr = smoothstep(0.47, 0.44, max(abs(tf.x) + 0.0, abs(tf.y) * 0.96 + 0.0));
	vec3 tile = mix(vec3(0.018, 0.085, 0.085), vec3(0.026, 0.120, 0.112), th);
	tile *= 0.75 + 0.5 * smoothstep(0.5, -0.5, tf.y);
	float lamp = exp(-dot((p - vec2(-15.5, 21.0)) * vec2(0.09, 0.075), (p - vec2(-15.5, 21.0)) * vec2(0.09, 0.075)) * 1.6)
		+ exp(-dot((p - vec2(15.5, 21.0)) * vec2(0.09, 0.075), (p - vec2(15.5, 21.0)) * vec2(0.09, 0.075)) * 1.6);
	c = mix(vec3(0.008, 0.030, 0.032), tile, gr);
	c += vec3(0.75, 0.55, 0.28) * lamp * (0.06 + 0.22 * gr * (0.4 + 0.6 * smoothstep(0.30, 0.48, tf.y)));
	// the green light from the street breathes over the wall with the beat
	float g = exp(-abs(p.x) * 0.10) * smoothstep(24.0, 6.0, p.y);
	c += vec3(0.03, 0.30, 0.20) * g * (0.18 + 0.10 * heat * (0.5 + 0.5 * beat) + 0.3 * drive);
	// shelves: a board, its shadow under it
	for (int i = 0; i < 3; i++) {
		float y = 4.35 + 6.2 * float(i);
		float d = p.y - y;
		c *= 1.0 - 0.55 * smoothstep(-2.4, 0.0, d) * step(d, 0.0);
		if (abs(d) < 0.24) {
			float wood = ifbm(vec2(p.x * 0.7 + 9.0 * float(i), p.y * 9.0));
			c = mix(vec3(0.060, 0.022, 0.012), vec3(0.17, 0.070, 0.030), wood) * (0.7 + 1.1 * lamp);
			c += vec3(0.30, 0.18, 0.08) * smoothstep(0.17, 0.23, d) * (0.4 + lamp);
		}
	}
	// drawers below
	if (p.y < 4.0) {
		vec2 q = vec2(p.x, p.y + 2.4) / vec2(2.7, 1.62);
		vec2 qi = floor(q), qf = (q - qi - 0.5) * vec2(2.7, 1.62);
		float d = box(qf, vec2(1.20, 0.66));
		float wood = ifbm(vec2(p.x * 0.5 + ihash(qi) * 40.0, p.y * 6.0));
		vec3 w = mix(vec3(0.075, 0.026, 0.014), vec3(0.20, 0.080, 0.034), wood);
		w *= 0.55 + 0.45 * smoothstep(px, -px, d) + 0.35 * smoothstep(0.05, 0.0, abs(d + 0.05)) * step(0.0, qf.y);
		float pl = box(qf - vec2(0.0, 0.20), vec2(0.48, 0.17));
		vec3 brass = vec3(0.62, 0.42, 0.16) * (0.55 + 0.7 * smoothstep(-0.2, 0.3, qf.y - 0.1));
		w = mix(w, brass, smoothstep(px, -px, pl));
		w = mix(w, vec3(0.62, 0.56, 0.42), smoothstep(px, -px, pl + 0.06));
		float ink_ = step(0.45, vnoise(vec2(qf.x * 16.0 + ihash(qi) * 77.0, 1.0))) * smoothstep(px, -px, box(qf - vec2(0.0, 0.20), vec2(0.30, 0.035)));
		w = mix(w, vec3(0.10, 0.05, 0.04), ink_);
		float kn = length(qf + vec2(0.0, 0.26));
		w = mix(w, vec3(0.75, 0.50, 0.20) * (0.35 + 1.0 * smoothstep(0.14, -0.10, length(qf + vec2(0.05, 0.20)))), smoothstep(0.13 + px, 0.13, kn));
		c = w * (0.75 + 0.9 * lamp + vec3(0.0, 0.35, 0.22) * g);
	}
	// a blast: water rushes in from below, all bubbles
	float up = boom_t < 4.0 ? smoothstep(0.0, 0.75, boom_t) * (1.0 - smoothstep(2.4, 4.0, boom_t)) : 0.0;
	up = max(up, 0.0);
	if (up > 0.0 || drive > 0.01) {
		float lvl = -2.6 + 27.0 * up + 1.3 * drive * (1.0 - up);
		float wav = 0.35 * sin(p.x * 0.9 + clock * 3.0) + 0.2 * sin(p.x * 2.1 - clock * 4.0);
		float in_ = smoothstep(0.12, -0.12, p.y - lvl - wav);
		vec3 wa = c * vec3(0.35, 0.95, 0.85) + vec3(0.02, 0.20, 0.17);
		float b = 0.0;
		for (int i = 0; i < 3; i++) {
			float s = 0.9 + 0.8 * float(i);
			vec2 q = p / s + vec2(3.0 * float(i), -(clock * 2.2 + heat_t * 0.5) * (1.0 + 0.2 * float(i)) / s * 2.0);
			vec2 qi = floor(q);
			float h = ihash(qi + 31.0 * float(i));
			float d = length(q - qi - 0.5 - 0.2 * vec2(sin(clock * 2.0 + h * 40.0), 0.0));
			float R = 0.10 + 0.22 * h;
			b += (smoothstep(0.06, 0.0, abs(d - R)) * 0.7 + smoothstep(0.09, 0.03, length(q - qi - 0.5 + R * vec2(0.4, -0.4)))) * step(0.35, h);
		}
		wa += vec3(0.5, 0.95, 0.85) * b * 0.55;
		wa += vec3(0.7, 1.0, 0.95) * smoothstep(0.9, 0.0, lvl + wav - p.y) * (0.45 + 0.4 * vnoise(p * 5.0 + vec2(0.0, clock * 5.0)));
		c = mix(c, wa, in_);
	}
	ALBEDO = shown(c);
}
