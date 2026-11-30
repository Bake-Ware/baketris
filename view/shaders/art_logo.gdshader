shader_type spatial;
render_mode cull_back, fog_disabled;
// the logotype: hot metal, cooling towards its top, cracked; dark steel down its sides
uniform float y0 = 0.0;
uniform float y1 = 1.0;
varying vec3 op;
varying vec3 on;
void vertex() { op = VERTEX; on = NORMAL; }
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * n2(p); p = p * 2.03 + 7.0; a *= 0.5; } return s; }
void fragment() {
	float y = clamp((op.y - y0) / (y1 - y0), 0.0, 1.0);
	if (on.z > 0.5) {
		vec3 c = mix(vec3(1.0, 0.10, 0.015), vec3(1.0, 0.42, 0.02), smoothstep(0.0, 0.38, y));
		c = mix(c, vec3(1.0, 0.80, 0.22), smoothstep(0.34, 0.62, y));
		c = mix(c, vec3(1.0, 0.97, 0.86), smoothstep(0.60, 0.98, y));
		float cr = 1.0 - smoothstep(0.0, 0.035, abs(fb(op.xy * 1.9) - 0.5));
		c = mix(c, c * vec3(0.55, 0.22, 0.10), cr * (1.0 - y) * 0.75);
		ALBEDO = c * 0.25;
		EMISSION = c * 0.78;
		ROUGHNESS = 0.4;
	} else {
		float lit = 0.35 + 0.65 * clamp(on.x * 0.5 - on.y * 0.6 + 0.3, 0.0, 1.0);
		ALBEDO = vec3(0.20, 0.035, 0.03);
		METALLIC = 0.2;
		ROUGHNESS = 0.5;
		EMISSION = vec3(0.42, 0.045, 0.02) * lit * smoothstep(-0.9, 0.3, op.z * 1.5);
	}
}
