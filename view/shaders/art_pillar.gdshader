shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// the pillar of fire over what has hit: tongues that run up it, torn at its sides
uniform float power = 1.0;
uniform float seed_ = 1.0;
uniform float wide = 0.55;         // how much of the picture's width the body of it takes
uniform vec2 tile = vec2(3.0, 5.0);
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 6; i++) { s += a * n2(p); p = p * 2.03 + 7.0; a *= 0.5; } return s; }
void fragment() {
	float y = 1.0 - UV.y;                                  // 0 at its foot
	vec2 p = vec2((UV.x - 0.5) * 2.0, y);
	float w1 = fb(vec2(p.x * tile.x, y * tile.y) + seed_);
	p.x += (w1 - 0.5) * (0.35 + 0.5 * y) * wide;
	float lick = fb(vec2(p.x * tile.x * 2.6, y * tile.y * 0.55 + w1 * 0.6) + seed_ * 3.1);
	float body = wide * (0.42 + 0.70 * exp(-y * 5.0) + 0.55 * y);
	float d = abs(p.x) / body;
	float t = (1.0 - d) * 1.25 + (lick - 0.55) * (1.3 + 1.2 * y) - 0.30 * y;
	float a = smoothstep(0.0, 0.7, t) * smoothstep(1.0, 0.55, y) * smoothstep(1.0, 0.75, abs(UV.x - 0.5) * 2.0);
	vec3 c = mix(vec3(0.55, 0.035, 0.05), vec3(1.25, 0.24, 0.02), smoothstep(0.05, 0.45, t));
	c = mix(c, vec3(1.7, 0.72, 0.10), smoothstep(0.40, 0.80, t));
	c = mix(c, vec3(2.1, 1.65, 0.80), smoothstep(0.80, 1.20, t));
	ALBEDO = c * a * power;
}
