shader_type sky;
global uniform float clock;
global uniform float heat;
global uniform float beat;
float h21(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void sky() {
	vec2 p = EYEDIR.xy / (abs(EYEDIR.z) + 0.2);
	float u = clamp(p.y * 0.8 + 0.5, 0.0, 1.0);
	vec3 col = mix(vec3(0.0, 0.012, 0.022), vec3(0.01, 0.16, 0.20), u * u);
	float a = p.x * 0.9 + (p.y - 1.4) * 0.16 * p.x;
	float ray = vn(vec2(a * 5.0 + clock * 0.10, clock * 0.12)) * vn(vec2(a * 11.0 - clock * 0.15, 4.0));
	col += vec3(0.10, 0.55, 0.55) * smoothstep(0.12, 0.6, ray) * smoothstep(-0.2, 1.0, p.y) * (0.45 + 0.22 * heat + 0.15 * beat * heat * 0.4);
	col += mix(vec3(0.0), vec3(0.20, 0.02, 0.22), heat / 3.0) * (1.0 - u);
	COLOR = col;
}
