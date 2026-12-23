shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// What is out there: the Earth, close, turning under it; seas that shine, weather with its shadow on the ground, towns on the night
// side, lightning, the thin blue line of the air. All out, the sun comes up over the edge, and there are northern lights.
uniform float drive = 0.0;
uniform float boom = 0.0;
uniform float spin = 0.0;
const vec2 C = vec2(0.22, -1.42);
const float R = 1.98;
float land(vec2 p) {
	return ifbm(p * 1.35 + 0.35 * vec2(inoise(p * 2.1 + 3.0), inoise(p * 2.1 + 11.0))) + 0.16 * (inoise(p * 11.0) - 0.5) + 0.07 * (inoise(p * 27.0) - 0.5);
}
float cloud(vec2 p) {
	vec2 w = vec2(ifbm(p * 1.5 + 20.0), ifbm(p * 1.5 + 45.0));
	return ifbm(p * vec2(2.0, 3.1) + w * 2.3 + vec2(clock * 0.006, 0.0)) * 0.72 + 0.28 * ifbm(p * 9.0 + w * 3.0);
}
void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec2 d = (q - C) / R;
	float r = length(d);
	vec3 sun = normalize(vec3(mix(-0.62, -0.30, drive), 0.50, 0.42));       // where its light comes from
	vec3 c = vec3(0.0);
	float px = fwidth(r);
	// stars, a bit of the galaxy
	if (r > 0.99) {
		vec2 g = q * 26.0, i = floor(g);
		float h = ihash(i), s = length(fract(g) - 0.5 - 0.35 * vec2(sin(h * 60.0), cos(h * 90.0)));
		float m = fract(h * 91.0);
		c += mix(vec3(0.6, 0.75, 1.0), vec3(1.0, 0.85, 0.65), fract(h * 17.0)) * smoothstep(0.07 + 0.06 * m, 0.0, s) * step(0.62, h) * (0.15 + 1.1 * m * m * m);
		g = q * 61.0 + 9.0; h = ihash(floor(g));
		c += vec3(0.55, 0.62, 0.8) * step(0.90, h) * smoothstep(0.22, 0.0, length(fract(g) - 0.5)) * 0.35;
		float band = q.x * 0.62 + q.y * 0.79 - 0.55;
		float mw = exp(-band * band * 14.0) * (0.35 + 0.9 * ifbm(q * 3.0 + 7.0)) * smoothstep(0.75, 0.30, ifbm(q * vec2(4.0, 5.0) + 31.0));
		c += mix(vec3(0.050, 0.060, 0.12), vec3(0.14, 0.085, 0.11), ifbm(q * 2.0)) * mw * 1.1;
	}
	float lim = atan(d.y, d.x);
	vec2 sd2 = normalize(sun.xy);
	float day_l = smoothstep(-0.75, 0.55, dot(d / max(r, 0.001), sd2) + 0.25);
	if (r < 1.0) {
		vec3 n = vec3(d, sqrt(max(1.0 - r * r, 0.0)));
		// tipped over so that what one looks down on is its middle
		const float T = 0.95;
		vec3 a = vec3(n.x, n.y * cos(T) - n.z * sin(T), n.y * sin(T) + n.z * cos(T));
		vec2 g = vec2(atan(a.x, a.z) * 1.35 + spin, asin(clamp(a.y, -1.0, 1.0)) * 1.55) * 1.75;
		float det = 1.0;
		float l = land(g), sea = smoothstep(0.525, 0.505, l);
		float lat = abs(a.y);
		vec3 ground = mix(vec3(0.030, 0.095, 0.022), vec3(0.27, 0.17, 0.075), smoothstep(0.42, 0.62, inoise(g * 1.7 + 60.0) * 0.6 + 0.4 * inoise(g * 6.0)));
		ground = mix(ground, vec3(0.10, 0.075, 0.05), smoothstep(0.60, 0.70, l));
		ground = mix(ground, vec3(0.62, 0.66, 0.72), smoothstep(0.68, 0.74, l + 0.10 * lat));
		ground *= 0.65 + 0.7 * inoise(g * 19.0);
		vec3 water = mix(vec3(0.006, 0.036, 0.105), vec3(0.015, 0.17, 0.22), smoothstep(0.44, 0.525, l));
		vec3 s = mix(ground, water, sea);
		float cl = cloud(g), cs = cloud(g + vec2(0.020, -0.028));
		float cv = smoothstep(0.50, 0.70, cl);
		s *= 1.0 - 0.55 * smoothstep(0.50, 0.70, cs);
		float nl = dot(n, sun);
		float day = smoothstep(-0.10, 0.34, nl);
		float gl = pow(max(dot(n, normalize(sun + vec3(0.0, 0.0, 1.0))), 0.0), 38.0) * sea;
		vec3 white = vec3(0.70, 0.75, 0.82) * (0.62 + 0.75 * clamp((cl - cs) * 5.0 + 0.45, 0.0, 1.0));
		vec3 lit = mix(s * 1.35 + vec3(0.85, 0.70, 0.45) * gl * 0.55, white, cv * 0.94);
		lit *= mix(vec3(1.0, 0.42, 0.20), vec3(1.0), smoothstep(0.0, 0.42, nl));
		c = lit * day * 0.98;
		float nt = 1.0 - smoothstep(-0.16, 0.12, nl);                       // the night: towns along the roads, storms
		if (nt > 0.0) {
			float web = 1.0 - abs(inoise(g * 6.5 + 2.0) - 0.5) * 9.0, web2 = 1.0 - abs(inoise(g * 9.0 + 33.0) - 0.5) * 9.0;
			float pop = smoothstep(0.42, 0.75, inoise(g * 2.3 + 90.0));
			float spark = step(0.55, ihash(floor(g * 92.0))) * smoothstep(0.6, 0.1, length(fract(g * 92.0) - 0.5));
			float town = (max(web, 0.0) + max(web2, 0.0) * 0.7) * pop + pow(max(inoise(g * 13.0) - 0.55, 0.0) * 2.4, 2.0) * 3.0 * pop;
			c += vec3(1.0, 0.52, 0.17) * town * (0.18 + 1.5 * spark) * (1.0 - sea) * (1.0 - 0.8 * cv) * nt * 0.95;
			vec2 lg = floor(g * 2.2);
			float fl = step(0.90, ihash(lg + floor(clock * 6.0) * 13.0)) * step(0.80, ihash(lg + 77.0 + floor(clock * 0.8)));
			c += vec3(0.55, 0.65, 1.0) * fl * cv * nt * exp(-dot(fract(g * 2.2) - 0.5, fract(g * 2.2) - 0.5) * 14.0) * 0.8;
			c += vec3(0.010, 0.016, 0.034) * (1.0 + cv) * nt;
		}
		float air = pow(r, 14.0);
		c = mix(c, mix(vec3(0.012, 0.030, 0.085), vec3(0.17, 0.42, 0.88), day_l), air * 0.72);
	}
	// the air's edge
	float o = max(r - 1.0, 0.0);
	float rim = exp(-o * 62.0) * step(1.0, r) + smoothstep(1.0 - 0.006, 1.0, r) * step(r, 1.0);
	c += mix(vec3(0.015, 0.040, 0.13), vec3(0.20, 0.52, 1.0), day_l) * rim * 0.85;
	c += vec3(0.35, 0.9, 0.55) * exp(-pow((r - 1.022) * 150.0, 2.0)) * 0.05;
	if (drive > 0.0) {
		// green fire over the pole, and the sun
		float cu = 0.035 * sin(lim * 17.0 + clock * 0.5) + 0.02 * sin(lim * 41.0 - clock * 0.8);
		float ht = (r - 1.0 - 0.012 - max(cu, -0.01) * 0.5) / (0.17 + 0.10 * inoise(vec2(lim * 14.0 + clock * 0.3, 4.0)));
		float fold = 0.35 + 0.9 * inoise(vec2(lim * 46.0 + 3.0 * sin(lim * 9.0 + clock * 0.4), clock * 0.5)) * inoise(vec2(lim * 130.0, 9.0 + clock * 0.3));
		float au = smoothstep(0.0, 0.05, ht) * exp(-max(ht, 0.0) * 2.6) * step(0.0, ht) * fold * smoothstep(0.35, 0.95, d.x * 1.3 + 0.45);
		c += mix(vec3(0.06, 0.95, 0.42), vec3(0.62, 0.12, 0.85), clamp(ht * 1.3, 0.0, 1.0)) * au * drive * (1.5 + 0.35 * beat);
		vec2 sp = C + normalize(vec2(-0.86, 0.72)) * R * (0.985 + 0.045 * drive);
		vec2 v = q - sp;
		float sr = length(v), sa = atan(v.y, v.x);
		float ray = pow(0.5 + 0.5 * sin(sa * 9.0 + 1.0 + 0.3 * sin(clock * 0.7)), 7.0) * 0.6 + pow(0.5 + 0.5 * sin(sa * 23.0 - clock * 0.2), 9.0) * 0.35;
		c += vec3(1.0, 0.80, 0.52) * drive * (exp(-sr * 13.0) * 4.0 + exp(-sr * 3.2) * (0.42 + 1.0 * ray) * (0.85 + 0.25 * beat));
		c += vec3(1.0, 0.50, 0.18) * drive * exp(-abs(r - 1.004) * 90.0) * exp(-sr * 1.1) * 2.2;
	}
	c *= 1.0 + 0.2 * mood.w + 0.8 * boom;
	c = mix(c, c * vec3(1.0, 0.45, 0.38), mood.x * 0.35);
	ALBEDO = shown(c);
}
