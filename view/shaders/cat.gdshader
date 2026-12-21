shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The garage's cat: lies on the end of the beam, watches the falling piece, is gone before a blast
// arrives and looks over the edge when it is quiet again.
uniform vec2 look = vec2(0.0);
uniform float duck = 0.0;         // 1: gone
uniform float blink = 0.0;
uniform float tail = 0.0;
uniform float perk = 0.0;         // ears up
uniform vec3 rim : source_color = vec3(1.0, 0.62, 0.28);
float el(vec2 p, vec2 r) { float k = length(p / r); return (k - 1.0) * min(r.x, r.y); }
float seg(vec2 p, vec2 a, vec2 b, float ra, float rb) { vec2 q = p - a, d = b - a; float h = clamp(dot(q, d) / dot(d, d), 0.0, 1.0); return length(q - d * h) - mix(ra, rb, h); }
float tri(vec2 p, vec2 a, vec2 b, vec2 c) {
	vec2 e0 = b - a, e1 = c - b, e2 = a - c;
	vec2 v0 = p - a, v1 = p - b, v2 = p - c;
	float s = sign(e0.x * e2.y - e0.y * e2.x);
	float d = max(max(s * (v0.y * e0.x - v0.x * e0.y) / length(e0), s * (v1.y * e1.x - v1.x * e1.y) / length(e1)), s * (v2.y * e2.x - v2.x * e2.y) / length(e2));
	return d;
}
float sm(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }
float cat(vec2 p, out vec2 hp) {
	vec2 q = p + vec2(0.0, duck * 1.55);
	float d = el(q - vec2(0.42, 0.30), vec2(0.86, 0.40));
	d = sm(d, el(q - vec2(0.86, 0.36), vec2(0.42, 0.38)), 0.12);
	hp = q - vec2(-0.42, 0.60) - look * vec2(0.05, 0.03);
	float hd = el(hp, vec2(0.37, 0.31));
	float up = 0.06 * perk;
	hd = min(hd, tri(hp, vec2(-0.35, 0.10), vec2(-0.05, 0.26), vec2(-0.31 - 0.02 * perk, 0.52 + up)) - 0.02);
	hd = min(hd, tri(hp, vec2(0.05, 0.26), vec2(0.35, 0.10), vec2(0.31 + 0.02 * perk, 0.52 + up)) - 0.02);
	d = sm(d, hd, 0.10);
	d = min(d, seg(q, vec2(-0.70, 0.06), vec2(-0.20, 0.07), 0.09, 0.10));                    // its paws
	d = max(d, -p.y);                                                                        // (behind the beam)
	// the tail hangs down the post
	vec2 a = vec2(1.16, 0.20), t1 = vec2(1.34 + 0.05 * sin(tail), -0.45), t2 = vec2(1.24 + 0.22 * sin(tail - 0.7), -1.05), t3 = vec2(1.36 + 0.34 * sin(tail - 1.5), -1.42);
	float td = min(seg(p, a, t1, 0.10, 0.085), min(seg(p, t1, t2, 0.085, 0.075), seg(p, t2, t3, 0.075, 0.06)));
	td = max(td, -(1.0 - duck) * 9.0 + 8.2);
	return min(d, td);
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(3.6, 3.6);
	p.y = -p.y - 0.3;
	vec2 hp, h2;
	float d = cat(p, hp);
	float px = fwidth(p.x) + 0.001;
	float a = smoothstep(px, -px, d);
	vec2 g = vec2(cat(p + vec2(0.03, 0.0), h2) - d, cat(p + vec2(0.0, 0.03), h2) - d) / 0.03;
	vec3 c = vec3(0.018, 0.015, 0.014);
	c += rim * (0.55 * smoothstep(0.075, 0.0, -d) * clamp(dot(g, normalize(vec2(-0.6, 1.0))), 0.0, 1.0));
	c += rim * 0.035 * smoothstep(0.35, 0.0, -d);
	if (duck < 0.98) {                                                                       // the eyes
		for (float s = -1.0; s < 2.0; s += 2.0) {
			vec2 e = hp - vec2(s * 0.155, 0.02) - look * 0.018;
			float open = 0.085 * (1.0 - blink) * (1.0 + 0.25 * perk) + 0.002;
			float ed = length(e * vec2(0.82, 0.10 / open)) - 0.088;
			float em = smoothstep(px, -px, ed) * step(0.0, p.y);
			vec2 pu = e - look * vec2(0.035, 0.022);
			float sl = smoothstep(px, -px, length(pu * vec2(mix(2.7, 1.25, perk), 1.0)) - 0.066);
			vec3 ec = mix(vec3(0.75, 0.95, 0.20), vec3(1.0, 0.80, 0.12), 0.5 + 0.5 * e.y * 10.0);
			ec = mix(ec, vec3(0.0), sl);
			ec += vec3(1.0) * smoothstep(0.022, 0.010, length(e - vec2(-0.03, 0.03)));
			c = mix(c, ec, em);
		}
		c = mix(c, vec3(0.35, 0.16, 0.13), smoothstep(px, -px, el(hp - vec2(0.0, -0.085), vec2(0.035, 0.022))));
	}
	ALBEDO = c;
	ALPHA = a;
}
