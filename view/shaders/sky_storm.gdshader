shader_type sky;
global uniform float clock;
global uniform float heat_t;
global uniform float heat;
global uniform float beat;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 5; i++) { s += a * vn(p); p = p * 2.03 + 11.0; a *= 0.5; } return s; }
void sky() {
	vec2 p = EYEDIR.xy / (abs(EYEDIR.z) + 0.25);
	float t = clock * 0.05 + heat_t * 0.04;
	float c = fb(p * 1.5 + vec2(t, 0.0) + fb(p * 2.2 - t) * 0.9);
	float u = clamp(p.y * 0.6 + 0.45, 0.0, 1.0);
	vec3 col = mix(vec3(0.004, 0.007, 0.014), mix(vec3(0.016, 0.024, 0.042), vec3(0.075, 0.098, 0.145), smoothstep(0.35, 0.75, c)), smoothstep(0.25, 0.75, c + u * 0.25));
	col += vec3(0.20, 0.17, 0.10) * exp(-pow((p.y + 0.06) * 6.0, 2.0)) * smoothstep(0.75, 0.35, c);       // a last cold strip of day under it
	float k = floor((clock * 0.45 + heat_t * 0.35));
	float on = step(0.55 - 0.12 * heat, h21(vec2(k, 3.0)));
	float ft = fract((clock * 0.45 + heat_t * 0.35));
	float fl = on * (exp(-ft * 9.0) + 0.6 * exp(-abs(ft - 0.16) * 40.0));
	float bx = (h21(vec2(k, 8.0)) - 0.5) * 3.6;
	bx += sign(bx) * 0.75;
	float wob = (fb(vec2(p.y * 3.0 + k * 7.0, k)) - 0.5) * 0.9 + (vn(vec2(p.y * 14.0, k)) - 0.5) * 0.10;
	float bolt = exp(-abs(p.x - bx - wob) * 75.0) * step(-0.35, p.y);
	col += vec3(0.50, 0.62, 0.95) * fl * (0.16 + 0.45 * exp(-abs(p.x - bx) * 2.2)) * smoothstep(0.3, 0.8, c);
	col += vec3(0.8, 0.9, 1.3) * bolt * fl * 1.6;
	col += vec3(0.05, 0.10, 0.18) * heat * 0.25 * smoothstep(0.5, 0.9, c);
	COLOR = col;
}
