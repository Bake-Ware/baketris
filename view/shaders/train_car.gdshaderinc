// A model railway's rolling stock, painted tin, in one calm colour a piece. p: the place in its square, y up, -0.5..0.5; n: how far in from the outline of
// the whole piece; down: wheels under it (nothing of its own below), up: a roof on it. Gives how far each place stands out; c its colour, gl how much it
// shines, em its own light. k: 0 a coach, 1 a tank, 2 coal, 3 cattle, 4 the circus, 5 a load under canvas, 6 timber; 7 the engine, seen from the front.
float tc_box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }

float car(vec2 p, int k, vec3 col, float roll, float n, bool down, bool up, out vec3 c, out float gl, out float em) {
	vec3 dark = vec3(0.022, 0.019, 0.022), deep = col * 0.42, pale = mix(col, vec3(1.0, 0.93, 0.78), 0.45);
	c = col; gl = 0.7; em = 0.0;
	float h = 0.80, px = 0.012;
	if (down && p.y < -0.26) {                                        // wheels, only here; between them it is dark
		c = dark; gl = 0.0; h = 0.10;
		for (int i = 0; i < 2; i++) {
			vec2 w = p - vec2(i == 0 ? -0.235 : 0.235, -0.340);
			float r = length(w);
			if (r < 0.125) {
				float a = atan(w.y, w.x) + roll;
				c = r > 0.092 ? vec3(0.50, 0.51, 0.55) : r < 0.030 ? vec3(0.55, 0.42, 0.20) : (abs(fract(a * 0.6366) - 0.5) < 0.20 ? deep * 1.3 : dark * 2.0);
				gl = r > 0.092 ? 0.8 : 0.2; h = r > 0.092 ? 0.65 : 0.45;
			}
		}
		if (p.y < -0.462) { c = vec3(0.20, 0.17, 0.15); h = 0.3; }        // the rail
		return h;
	}
	// the body: rounded where the piece ends, light above, dark below
	c = col * (0.88 + 0.22 * p.y);
	h = 0.80 - 0.40 * smoothstep(0.13, 0.03, n);
	if (up && p.y > 0.325) { c = mix(pale, col, 0.25); h = 0.95 - 1.4 * (p.y - 0.325); if (p.y < 0.345) { c = deep; h = 0.4; } }
	if (down && p.y < -0.205) { c = deep; h = 0.55; gl = 0.3; }
	// one thing each, and no more
	vec2 q = p - vec2(0.0, 0.05);
	if (k == 7) {
		float r = length(q);
		if (r < 0.265) {
			c = r > 0.222 ? vec3(0.92, 0.60, 0.18) : deep * 0.55; gl = 1.0; h = r > 0.222 ? 1.0 : 0.75;
			if (r < 0.105) { c = vec3(1.0, 0.86, 0.52); em = 0.95; h = 1.0; } else if (r < 0.135) { c = vec3(0.92, 0.60, 0.18); h = 1.05; }
		} else if (r < 0.285) { c = deep * 0.6; h = 0.4; }
	} else if (k == 0) {
		float w = tc_box(q, vec2(0.150, 0.110), 0.045);
		if (w < 0.0) { c = vec3(1.0, 0.72, 0.34); em = 0.60 * smoothstep(0.0, -0.03, w) + 0.1; h = 0.45; gl = 0.2; } else if (w < 0.028) { c = pale; h = 0.95; }
	} else if (k == 1) {
		float d = tc_box(q, vec2(0.150, 0.150), 0.150);
		if (d < 0.0) { c = mix(col, pale, 0.55); h = 0.80 + 1.4 * min(-d, 0.13); gl = 1.0; } else if (d < 0.024) { c = deep; h = 0.5; }
	} else if (k == 2) {
		float d = max(abs(q.x) * 0.92 + q.y * 0.55 - 0.150, -q.y - 0.105);
		if (d < 0.0) { c = dark * 1.8 + 0.03 * step(0.6, vnoise(p * 21.0)); h = 0.85 + 0.35 * vnoise(p * 13.0); gl = 0.4; }
	} else if (k == 3) {
		float y = abs(abs(q.y) - 0.065);
		if (y < 0.026 && abs(q.x) < 0.200) { c = deep * 0.55; h = 0.35; gl = 0.1; }
	} else if (k == 4) {
		float d = abs(q.x) + abs(q.y) - 0.190;
		if (d < 0.0) { c = pale; h = 0.95; if (d > -0.035) { c = vec3(0.92, 0.62, 0.20); } }
	} else if (k == 5) {
		float d = abs(q.y - 0.045 * cos(q.x * 9.0)) - 0.042;
		if (d < 0.0 && abs(q.x) < 0.235) { c = pale; h = 0.95; }
	} else {
		float r = min(length(vec2(abs(q.x) - 0.105, q.y + 0.065)), length(q - vec2(0.0, 0.110)));
		if (r < 0.098) { c = mix(pale, vec3(0.95, 0.76, 0.48), 0.5) * (0.80 + 0.20 * step(0.045, r)); h = 0.95; gl = 0.1; } else if (r < 0.118) { c = deep * 0.7; h = 0.5; }
	}
	return h;
}
