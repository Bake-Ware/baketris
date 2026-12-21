shader_type sky;
global uniform float clock;
global uniform float heat_t;
global uniform float heat;
global uniform float beat;
float h21(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y * 1.6 + 0.35, 0.0, 1.0);
	vec3 col = mix(vec3(0.10, 0.22, 0.34), vec3(0.008, 0.02, 0.06), up);
	if (d.y > -0.2) {
		vec2 sp = d.xy / (abs(d.z) + 0.3) * 60.0;
		float s = h21(floor(sp));
		col += vec3(0.8, 0.9, 1.0) * step(0.985, s) * smoothstep(0.45, 0.1, length(fract(sp) - 0.5)) * (0.5 + 0.5 * sin(clock * 2.0 + s * 400.0));
	}
	vec2 p = vec2(d.x / (abs(d.z) + 0.25) * 2.2, d.y);
	float spd = clock * 0.05 + heat_t * 0.05;
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float curve = 0.16 + 0.10 * fk + 0.14 * (vn(vec2(p.x * 1.1 + fk * 7.0 + spd, spd * 0.7)) - 0.5) * 2.0;
		float above = p.y - curve;
		float ray = 0.45 + 0.55 * vn(vec2(p.x * 14.0 + fk * 3.0, spd * 5.0));
		float a = smoothstep(-0.03, 0.02, above) * exp(-max(0.0, above) * 5.5) * ray;
		vec3 ac = mix(vec3(0.10, 1.0, 0.65), vec3(0.65, 0.25, 1.0), clamp(above * 3.0 + fk * 0.3, 0.0, 1.0));
		col += ac * a * (0.30 + 0.26 * heat + 0.10 * beat * heat);
	}
	COLOR = col;
}
