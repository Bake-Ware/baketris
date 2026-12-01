shader_type sky;
global uniform float heat;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void sky() {
	vec2 p = EYEDIR.xy / (abs(EYEDIR.z) + 0.2);
	float u = clamp(p.y * 0.75 + 0.3, 0.0, 1.0);
	vec3 low = mix(vec3(0.34, 0.20, 0.26), vec3(0.72, 0.22, 0.14), heat / 3.0);
	vec3 col = mix(low, vec3(0.03, 0.045, 0.11), smoothstep(0.0, 0.85, u));
	vec2 m = p - vec2(0.95, 0.72);
	float r = length(m);
	float rad = 0.21 + 0.015 * heat;
	col = mix(col, mix(vec3(0.95, 0.90, 0.78), vec3(1.0, 0.55, 0.30), heat / 3.0), smoothstep(rad, rad - 0.008, r));
	col += vec3(0.5, 0.45, 0.4) * exp(-r * 3.2) * 0.22;
	vec2 sp = p * 60.0;
	float s = h21(floor(sp));
	col += step(0.985, s) * smoothstep(0.3, 0.05, length(fract(sp) - 0.5)) * 0.6 * smoothstep(0.4, 0.9, u) * step(rad, r);
	float y = p.y + 0.04 * sin(p.x * 5.0) + 0.10 * abs(fract(p.x * 0.7 + 0.2) - 0.5);
	col = mix(col, vec3(0.06, 0.05, 0.09), smoothstep(0.06, 0.04, y - 0.02));
	col = mix(col, vec3(0.12, 0.09, 0.14), smoothstep(0.16, 0.13, y + 0.06 * sin(p.x * 2.3)) * 0.4);
	COLOR = col;
}
