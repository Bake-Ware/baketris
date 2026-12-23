shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// Inside the tent, late: cloth in two colours drawn up to its middle, bulbs strung from there to the sides, a gable of planks with the evening
// behind its windows, and a hall that goes back and back, table after table.
uniform vec2 span = vec2(74.6, 46.6);
uniform float drive = 0.0;
uniform float boom = 0.0;
varying vec2 at;
void vertex() { at = (UV - 0.5) * vec2(1.0, -1.0) * span; }
vec3 bulb(float i) {
	float k = fract(i * 0.2 + floor(heat_t * 1.3) * 0.2);
	vec3 w = vec3(1.0, 0.58, 0.20);
	vec3 g = k < 0.2 ? vec3(1.0, 0.16, 0.08) : k < 0.4 ? vec3(1.0, 0.62, 0.08) : k < 0.6 ? vec3(0.20, 0.85, 0.25) : k < 0.8 ? vec3(0.18, 0.45, 1.0) : vec3(1.0, 0.30, 0.65);
	return mix(w, g, drive * 0.85);
}
void fragment() {
	vec2 p = at;
	float px = fwidth(p.x) + 0.001;
	vec3 c;
	vec2 o = p - vec2(0.0, 26.5);                                       // where the cloth is gathered
	float an = atan(o.x, -o.y), r = length(o);
	float bay = an * 6.0, bi = floor(bay), bf = fract(bay) - 0.5;
	float hem = 2.0 + 0.055 * p.x * p.x * 0.10 + 1.5 * bf * bf * 4.0;      // each length of it hangs in a bow
	hem += 0.10 * sin(clock * 0.7 + bi);
	if (p.y > hem) {
		float fold = sin(bf * 16.0 + sin(r * 0.25 + bi) * 0.8), sag = 1.0 - 4.0 * bf * bf;
		vec3 a = vec3(0.42, 0.27, 0.13), b = vec3(0.018, 0.070, 0.24);
		float str = smoothstep(px * 1.2, -px * 1.2, abs(abs(bf) - 0.27) * r * 0.166 - 0.04 * r * 0.166);
		c = mod(bi, 2.0) < 0.5 ? a : b;
		c = mix(c, mod(bi, 2.0) < 0.5 ? b : a, str);
		c *= 0.52 + 0.13 * fold * (0.4 + 0.6 * smoothstep(3.0, 20.0, r)) + 0.42 * sag;
		c *= 0.16 + 0.55 * exp(-pow((r - 21.0) / 15.0, 2.0));
		float he = p.y - hem;
		c = mix(c, vec3(0.62, 0.36, 0.08) * (0.6 + 0.4 * step(0.5, fract(p.x * 1.4))), smoothstep(0.62, 0.55, he));   // fringe
	} else {
		// the gable: planks, windows, and below them the hall
		float pl = p.x * 0.55, pi_ = floor(pl), h = ihash(vec2(pi_, 3.0));
		c = vec3(0.110, 0.042, 0.014) * (0.75 + 0.5 * h) * (0.75 + 0.4 * vnoise(vec2(p.x * 5.0, p.y * 0.4 + h * 9.0)));
		c *= 1.0 - 0.6 * smoothstep(0.06, 0.02, abs(fract(pl) - 0.5) < 0.5 ? 0.5 - abs(fract(pl) - 0.5) : 0.0);
		float y = p.y + 4.0;
		if (y < 0.0) {                                                  // tables, far to near
			float d = 9.0 / (0.6 - y), row = d * 1.6, ri = floor(row), rf = fract(row);
			vec3 tb = mix(vec3(0.10, 0.045, 0.018), vec3(0.34, 0.17, 0.06), smoothstep(0.35, 0.40, rf));
			float mx = p.x * d * 0.30 + ri * 0.4, mh = ihash(vec2(floor(mx), ri));
			vec2 mq = vec2(fract(mx) - 0.5, rf - 0.45);
			float mg = step(0.35, mh) * smoothstep(0.24, 0.20, abs(mq.x)) * step(abs(mq.y), 0.26);
			tb = mix(tb, mq.y < -0.08 ? vec3(0.75, 0.62, 0.45) : vec3(0.62, 0.27, 0.03), mg);
			c = mix(tb, vec3(0.16, 0.07, 0.03), clamp(d * 0.055, 0.0, 0.85));
		}
		c += vec3(0.40, 0.15, 0.03) * 0.28 * exp(-abs(y - 1.0) * 0.25);
		c *= 1.0 - 0.6 * smoothstep(1.6, 0.0, hem - p.y);                    // the cloth's shadow
	}
	// strings of bulbs
	for (int i = 0; i < 4; i++) {
		float fi = float(i), s = p.x, top = 21.0 - fi * 4.4, w = 13.0 + fi * 2.0;
		float x = mod(s + fi * 5.0, w) - w * 0.5, sway = 0.12 * sin(clock * 0.9 + fi * 2.0 + floor((s + fi * 5.0) / w));
		float yy = top - 2.3 + 2.3 * pow(abs(x) / (w * 0.5), 2.0) + sway;
		c *= 1.0 - 0.75 * smoothstep(0.07 + px, 0.03, abs(p.y - yy));
		float st = 1.55, bx = (floor(s / st) + 0.5) * st, xx = mod(bx + fi * 5.0, w) - w * 0.5;
		float by = top - 2.3 + 2.3 * pow(abs(xx) / (w * 0.5), 2.0) + sway - 0.35;
		float d = length(vec2(s - bx, p.y - by)), id = floor(s / st) + fi * 2.0;
		vec3 b = bulb(id);
		float on_ = mix(0.85 + 0.15 * sin(clock * 1.3 + id * 2.0), 0.35 + 0.9 * step(0.5, fract(id * 0.5 + heat_t * 0.7)), drive) + boom;
		c += b * on_ * (0.95 * smoothstep(0.30, 0.18, d) + 0.34 * exp(-d * d * 0.9)) ;
	}
	c += vec3(0.30, 0.15, 0.05) * (0.10 + 0.05 * heat * beat + 0.3 * boom) * exp(-length(p - vec2(0.0, 5.0)) * 0.04);
	c *= 1.0 + 0.2 * mood.w;
	c = mix(c, c * vec3(1.0, 0.5, 0.42), mood.x * 0.4);
	ALBEDO = shown(c);
}
