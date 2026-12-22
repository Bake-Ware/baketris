shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// the cover's backdrop: light and smoke bursting from where the piece hits
uniform vec2 at = vec2(0.5, 0.65);
uniform float aspect = 1.0;
uniform float seed_ = 1.0;
uniform float night = 1.0;          // how soon it is dark round it
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 6; i++) { s += a * n2(p); p = p * 2.03 + 7.0; a *= 0.5; } return s; }
void fragment() {
	vec2 d = (UV - at) * vec2(aspect, 1.0);
	float r = length(d);
	vec2 an = d / max(r, 1e-4);                          // (not the angle: that has a seam)
	float smoke = fb(d * 3.2 + vec2(seed_, fb(d * 4.0 + seed_) * 1.6));
	float rays = n2(an * 9.0 + 40.0 + seed_ * 3.0) * 0.6 + n2(an * 26.0 + 70.0) * 0.4;
	rays = smoothstep(0.35, 0.85, rays);
	vec3 deep = vec3(0.012, 0.010, 0.040), vio = vec3(0.16, 0.035, 0.26), mag = vec3(0.62, 0.07, 0.22), ora = vec3(1.25, 0.34, 0.05), hot = vec3(2.2, 1.15, 0.36);
	float g = r * (1.15 - 0.30 * smoke) * night;
	vec3 c = mix(ora, mag, smoothstep(0.10, 0.34, g));
	c = mix(c, vio, smoothstep(0.26, 0.60, g));
	c = mix(c, deep, smoothstep(0.50, 1.05, g));
	c = mix(hot, c, smoothstep(0.0, 0.16, g));
	c *= 0.55 + 0.75 * smoke;
	c += mix(vec3(0.9, 0.22, 0.05), vec3(0.14, 0.10, 0.60), smoothstep(0.2, 0.8, r)) * rays * exp(-r * 2.6) * 0.9;
	// the light coming down with the piece
	float col = exp(-d.x * d.x * 190.0) * smoothstep(0.02, -0.25, d.y);
	c += vec3(1.1, 0.38, 0.07) * col * (0.5 + 0.8 * fb(vec2(d.x * 30.0, d.y * 5.0 + seed_)));
	ALBEDO = c;
}
