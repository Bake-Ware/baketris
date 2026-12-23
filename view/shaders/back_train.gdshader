shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// The attic: a board with a painted sky stands behind the layout, painted hills on it; over its edge the room, a slanting window, the night.
uniform float drive = 0.0;
uniform float boom = 0.0;
void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c;
	float night = clamp(mood.y * 0.8 + drive, 0.0, 1.0);
	float edge = 0.60 + 0.012 * sin(q.x * 3.0);
	if (q.y < edge) {
		// paint: what a brush does
		vec2 b = q + 0.010 * vec2(vnoise(q * 40.0), vnoise(q * 40.0 + 9.0));
		float br = vnoise(vec2(b.x * 9.0, b.y * 70.0)) * 0.5 + vnoise(vec2(b.x * 22.0 + 5.0, b.y * 160.0)) * 0.5;
		vec3 day = mix(vec3(0.62, 0.62, 0.50), vec3(0.085, 0.27, 0.42), smoothstep(-0.35, 0.60, b.y));
		vec3 eve = mix(vec3(0.55, 0.22, 0.10), vec3(0.035, 0.045, 0.16), smoothstep(-0.35, 0.50, b.y));
		c = mix(day, eve, night) * (0.86 + 0.22 * br);
		// clouds, dabbed on
		vec2 g = vec2(b.x * 1.5 + 4.0, b.y * 4.6);
		float cl = ifbm(g), cu = ifbm(g + vec2(-0.05, 0.22));
		float cv = smoothstep(0.52, 0.64, cl) * smoothstep(-0.12, 0.10, b.y);
		c = mix(c, mix(vec3(0.42, 0.44, 0.48), vec3(0.92, 0.88, 0.78), clamp((cl - cu) * 5.0 + 0.55, 0.0, 1.0)) * mix(1.0, 0.42, night), cv * 0.9);
		// three rows of hills
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			float h = 0.20 - 0.16 * fi + 0.15 * sin(b.x * (2.4 + fi) + fi * 2.1) + 0.06 * sin(b.x * (6.1 - fi) + fi * 4.0);
			if (i == 0) h += 0.10 * (1.0 - abs(fract(b.x * 1.35 + 0.18) - 0.5) * 2.0);
			if (b.y < h) {
				vec3 hc = i == 0 ? vec3(0.17, 0.24, 0.33) : i == 1 ? vec3(0.11, 0.24, 0.17) : vec3(0.13, 0.25, 0.075);
				float lt = vnoise(vec2(b.x * 14.0 + b.y * 9.0, b.y * 11.0 + fi * 7.0));
				c = hc * (0.62 + 0.75 * lt) * (0.86 + 0.25 * br) * mix(1.0, 0.40, night);
				if (i == 0) c = mix(c, vec3(0.80, 0.84, 0.88) * mix(1.0, 0.5, night), smoothstep(0.12, 0.05, h - b.y + 0.06 * lt) * step(0.24, h));
				if (i == 2) { vec2 t = fract(b * vec2(26.0, 20.0)) - 0.5; c *= 1.0 - 0.45 * step(length(t), 0.34) * step(0.45, ihash(floor(b * vec2(26.0, 20.0)))); }
			}
		}
		c *= 0.92;
		if (drive > 0.0) {                                                // the lamp goes out and what was painted there in secret glows
			c *= mix(vec3(1.0), vec3(0.42, 0.40, 0.75), drive);
			vec2 sg = q * 13.0, si = floor(sg), sf = fract(sg) - 0.5;
			float h = ihash(si + 3.0), r = length(sf - 0.3 * vec2(sin(h * 50.0), cos(h * 31.0)));
			float st = step(0.62, h) * (smoothstep(0.075, 0.0, r) + 0.25 * exp(-r * 9.0)) * (0.45 + 0.55 * sin(clock * (1.0 + 2.0 * fract(h * 9.0)) + h * 40.0) * 0.8 + 0.2 * beat);
			c += vec3(0.75, 0.95, 0.55) * max(st, 0.0) * drive * smoothstep(0.02, 0.16, q.y) * 1.1;
			float tr = fract(clock * 0.16 + heat_t * 0.03), wh = floor(clock * 0.16 + heat_t * 0.03);          // and now and then one falls
			vec2 sh = q - vec2(mix(-1.7, 1.3, ihash(vec2(wh, 5.0))), 0.62) - vec2(1.0, -0.62) * (tr * 3.0 - 0.3);
			vec2 sd = vec2(dot(sh, normalize(vec2(1.0, -0.62))), dot(sh, normalize(vec2(0.62, 1.0))));
			c += vec3(0.9, 1.0, 0.7) * exp(-abs(sd.y) * 260.0) * smoothstep(-0.34, 0.0, sd.x) * step(sd.x, 0.0) * drive;
		}
		c = mix(c, vec3(0.30, 0.17, 0.08), smoothstep(edge - 0.018, edge - 0.012, q.y));
		c *= 1.0 - 0.6 * smoothstep(0.004, 0.0, abs(fract((q.x + 0.35) / 1.1) - 0.5) - 0.0015);      // where two boards meet
	} else {
		// boards under the roof, warm in the lamp's light
		float bd = q.y * 9.0 + 0.10 * q.x, i = floor(bd);
		float g = vnoise(vec2(q.x * 3.0 + i * 7.0, q.y * 90.0));
		c = mix(vec3(0.055, 0.024, 0.011), vec3(0.15, 0.066, 0.026), g) * (0.75 + 0.4 * ihash(vec2(i, 2.0)));
		c *= 1.0 - 0.65 * smoothstep(0.45, 0.5, abs(fract(bd) - 0.5));
		c *= 1.0 - 0.55 * drive;
		c *= 0.55 + 1.1 * exp(-pow((abs(q.x) - 1.42) * 1.8, 2.0) - pow((q.y - 0.62) * 1.6, 2.0));
		vec2 w = q - vec2(-1.42, 0.90);                                 // the window
		w.x += w.y * 0.25;
		vec2 a = abs(w) - vec2(0.26, 0.17);
		float d = max(a.x, a.y);
		if (d < 0.0) {
			c = mix(vec3(0.020, 0.035, 0.11), vec3(0.06, 0.05, 0.13), w.y * 3.0 + 0.5);
			c += step(0.985, ihash(floor(q * 95.0))) * (0.4 + 0.6 * sin(clock * 2.0 + q.x * 90.0) * 0.5);
			float m = length(w - vec2(0.10, 0.04));
			c = mix(c, vec3(0.95, 0.90, 0.70), smoothstep(0.062, 0.057, m) * smoothstep(0.050, 0.056, length(w - vec2(0.075, 0.055))));
			c += vec3(0.10, 0.10, 0.12) * exp(-m * 9.0);
			c = mix(c, vec3(0.13, 0.06, 0.026), step(min(abs(w.x), abs(w.y)), 0.009));
		} else if (d < 0.032) c = vec3(0.20, 0.095, 0.040) * (0.7 + 0.6 * smoothstep(0.032, 0.0, d));
		c *= 1.0 - 0.7 * smoothstep(0.05, 0.0, q.y - edge);
	}
	c *= 1.0 + 0.25 * mood.w + 0.5 * boom;
	c = mix(c, c * vec3(1.0, 0.46, 0.34), mood.x * 0.5);
	ALBEDO = shown(c);
}
