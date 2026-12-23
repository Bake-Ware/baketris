// THE MANSION: the light in it. Candles that a blast blows out and that are lit again one after the other, green when it gets tight; the moon;
// now and then lightning.
uniform float boom_ = 9.0;        // s since a blast
uniform float danger_ = 0.0;
uniform float drive_ = 0.0;
uniform float bolt = 0.0;         // lightning, now

float hm_lit(float r) { return boom_ > 5.0 ? 1.0 : max(smoothstep(0.05, 0.0, boom_), smoothstep(1.5 + 2.2 * r, 1.75 + 2.2 * r, boom_)); }
vec3 hm_fire() { return mix(vec3(1.0, 0.46, 0.12), vec3(0.12, 0.95, 0.42), clamp(smoothstep(0.30, 0.75, danger_) + 0.55 * drive_ * (0.5 + 0.5 * sin(clock * 0.7)), 0.0, 1.0)); }
float hm_flick(float s) { return 0.86 + 0.14 * sin(clock * 9.0 + s * 40.0) * sin(clock * 5.3 + s * 17.0); }
float hm_pool(vec3 w, vec3 n, vec3 at, float k) {
	vec3 d = at - w;
	float q = dot(d, d);
	return (0.22 + 0.78 * max(dot(n, d) / sqrt(q + 0.01), 0.0)) / (0.30 + q * k);
}
vec3 hm_light(vec3 w, vec3 n) {
	float s = w.x < 0.0 ? -1.0 : 1.0;
	vec3 l = vec3(0.035, 0.060, 0.090) * (0.75 + 0.35 * n.y + 0.25 * n.x * -s);
	vec3 f = hm_fire();
	l += f * hm_pool(w, n, vec3(s * 17.4, 8.6, -7.4), 0.050) * hm_flick(s) * hm_lit(0.5) * 1.05;
	l += f * hm_pool(w, n, vec3(s * 17.6, 1.4, 2.4), 0.060) * hm_flick(s + 0.4) * hm_lit(0.2) * 0.95;
	l += f * hm_pool(w, n, vec3(0.0, 24.0, -2.0), 0.022) * hm_flick(0.7) * hm_lit(0.8) * 0.75;
	l += vec3(0.65, 0.80, 1.0) * bolt * (0.35 + 0.65 * max(dot(n, vec3(-s * 0.55, 0.45, 0.70)), 0.0)) * 1.1;
	return l;
}
// where a candle goes when they all go up and dance (OVERDRIVE)
vec3 hm_float(vec3 at, float s) {
	float a = s * 6.28318 * 3.0 + clock * (0.35 + 0.25 * fract(s * 5.0));
	float r = (fract(s * 23.0) < 0.5 ? -1.0 : 1.0) * (9.3 + 8.0 * fract(s * 11.0));    // they keep to the sides of the well
	vec3 to = vec3(r + 1.5 * cos(a), 2.0 + 19.0 * fract(s * 7.3) + 1.1 * sin(clock * 0.9 + s * 30.0), -4.2 + 1.6 * sin(a));
	float k = smoothstep(0.0, 1.0, clamp(drive_ * 1.5 - 0.5 * fract(s * 3.0), 0.0, 1.0));
	return mix(vec3(0.0), to - at, k);
}
