shader_type spatial;
render_mode cull_back, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// Houses from above: a roof each of its own (gravel with its machines, tiles, a pool, a garden, a pitch, a landing place), walls with windows that
// one looks down along. INSTANCE_CUSTOM: x which roof, y its colour, z a seed; the instance's scale is its size.
uniform float night = 0.0;
uniform float shock = 0.0;
varying flat vec4 cu;
varying flat vec3 size;
varying vec3 op;
varying vec3 on;
void vertex() {
	cu = INSTANCE_CUSTOM;
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	op = VERTEX; on = NORMAL;
	float up = VERTEX.z + 0.5;
	VERTEX.xy += vec2(sin(clock * 31.0 + cu.z * 40.0), cos(clock * 27.0 + cu.z * 60.0)) * 0.035 * up * shock;
	VERTEX.z += up * 0.05 * shock * sin(clock * 23.0 + cu.z * 30.0);
}
float bx(vec2 p, vec2 b) { vec2 q = abs(p) - b; return max(q.x, q.y); }
vec3 wall_(float h) {
	h *= 6.0;
	return h < 1.0 ? vec3(0.56, 0.22, 0.13) : h < 2.0 ? vec3(0.62, 0.47, 0.28) : h < 3.0 ? vec3(0.17, 0.30, 0.42) : h < 4.0 ? vec3(0.56, 0.52, 0.46) : h < 5.0 ? vec3(0.24, 0.40, 0.33) : vec3(0.60, 0.33, 0.30);
}
void fragment() {
	vec3 w = wall_(cu.y), c = w, e = vec3(0.0);
	float rough = 0.85;
	if (on.z > 0.5) {
		vec2 p = op.xy * size.xy, b = size.xy * 0.5;
		float d = -bx(p, b), px = fwidth(p.x);
		int k = int(cu.x * 6.99);
		float g = vnoise(p * 6.0 + cu.z * 90.0);
		c = mix(vec3(0.20, 0.195, 0.19), w, 0.30) * (0.80 + 0.3 * g);
		if (k == 1) {                                                      // tiles to both sides of a ridge
			bool v = b.y > b.x; float x = v ? p.x : p.y, y = v ? p.y : p.x;
			c = mix(vec3(0.42, 0.13, 0.065), vec3(0.30, 0.10, 0.07), ihash(floor(vec2(x * 3.4, y * 2.2 + 0.5 * mod(floor(x * 3.4), 2.0))))) * (x > 0.0 != v ? 1.12 : 0.70);
			c *= 1.0 - 0.35 * smoothstep(0.35, 0.5, abs(fract(x * 3.4) - 0.5));
			if (abs(x) < 0.10) c = vec3(0.34, 0.14, 0.09);
		} else if (k == 2) {                                               // a pool, and who lies by it
			c = vec3(0.50, 0.42, 0.33) * (0.9 + 0.15 * g);
			vec2 q = p - vec2(0.0, b.y * 0.22);
			float pd = length(max(abs(q) - vec2(b.x * 0.62, b.y * 0.36) + 0.4, 0.0)) - 0.4;
			float wv = abs(vnoise(q * 2.6 + vec2(clock * 0.35, clock * 0.2)) - 0.5);
			if (pd < 0.0) { c = mix(vec3(0.015, 0.34, 0.50), vec3(0.20, 0.70, 0.78), smoothstep(0.10, 0.0, wv)); e = vec3(0.02, 0.55, 0.75) * night * 0.55; rough = 0.2; } else if (pd < 0.16) c = vec3(0.70);
			vec2 r = q - vec2(b.x * 0.25 * sin(clock * 0.21 + cu.z * 9.0), b.y * 0.12 * cos(clock * 0.17));
			if (abs(length(r) - 0.36) < 0.13) c = mix(vec3(0.95, 0.24, 0.22), vec3(0.95), step(0.5, fract(atan(r.y, r.x) * 0.955 + 0.02 * clock)));
			vec2 u = vec2(mod(p.x + 0.7, 1.4) - 0.7, p.y + b.y * 0.62);
			if (length(u) < 0.52 && abs(p.x) < b.x - 0.5) c = mix(vec3(0.92, 0.60, 0.08), vec3(0.95, 0.92, 0.85), step(0.5, fract(atan(u.y, u.x) * 1.273)));
		} else if (k == 3) {                                               // beds, a path, small trees
			c = mix(vec3(0.05, 0.17, 0.035), vec3(0.14, 0.27, 0.05), g);
			vec2 q = abs(fract(p * 0.62 + 0.5) - 0.5) / 0.62;
			if (min(q.x, q.y) < 0.13) c = vec3(0.45, 0.35, 0.22);
			vec2 t = fract(p * 0.62) - 0.5, ti = floor(p * 0.62);
			float h = ihash(ti + 9.0);
			if (length(t) < 0.34 && h > 0.3) c = (h > 0.75 ? vec3(0.70, 0.12, 0.24) : h > 0.55 ? vec3(0.70, 0.42, 0.05) : vec3(0.05, 0.22, 0.05)) * (0.7 + 0.9 * smoothstep(0.35, 0.0, length(t - vec2(-0.08, 0.10))));
		} else if (k == 4) {                                               // a ball field
			c = vec3(0.44, 0.17, 0.085);
			if (d > 0.45) c = vec3(0.10, 0.30, 0.26);
			float l = min(abs(d - 0.45), min(abs(p.y), abs(length(p) - min(b.x, b.y) * 0.32)));
			c = mix(c, vec3(0.80), smoothstep(px, 0.0, l - 0.045) * step(0.40, d));
		} else if (k == 5) {                                               // where one can land
			float r = length(p), m = min(b.x, b.y);
			c = vec3(0.105, 0.112, 0.13) * (0.9 + 0.2 * g);
			c = mix(c, vec3(0.80, 0.55, 0.05), smoothstep(px, 0.0, abs(r - m * 0.74) - 0.09));
			c = mix(c, vec3(0.80), smoothstep(px, 0.0, min(max(abs(abs(p.x) - m * 0.24) - 0.10, abs(p.y) - m * 0.36), max(abs(p.y) - 0.10, abs(p.x) - m * 0.24))));
			vec2 l = vec2(fract(atan(p.y, p.x) * 1.273) - 0.5, r - m * 0.88);
			e = vec3(0.2, 1.0, 0.4) * smoothstep(0.14, 0.05, length(l * vec2(r / 1.273, 1.0))) * (0.3 + 0.8 * step(0.5, fract(clock * 0.8)));
		} else {                                                           // machines, a lift's house, a tank
			vec2 q = p - vec2(b.x * 0.35, b.y * 0.30);
			float m1 = bx(q, vec2(0.85, 0.62)), m2 = length(p + vec2(b.x * 0.40, b.y * 0.25)) - 0.72;
			vec2 q3 = p - vec2(-b.x * 0.35, b.y * 0.42);
			float m3 = bx(q3, vec2(0.5, 0.5));
			float sh = min(min(bx(q - vec2(0.25, -0.30), vec2(0.85, 0.62)), length(p + vec2(b.x * 0.40, b.y * 0.25) - vec2(0.25, -0.30)) - 0.72), bx(q3 - vec2(0.2, -0.25), vec2(0.5, 0.5)));
			if (sh < 0.0) c *= 0.5;
			if (m1 < 0.0) { c = vec3(0.40, 0.42, 0.44); vec2 fa = vec2(abs(q.x) - 0.42, q.y); float r = length(fa); if (r < 0.34) c = mix(vec3(0.05), vec3(0.32), step(0.0, sin(atan(fa.y, fa.x) * 4.0 + clock * 3.0))); }
			if (m2 < 0.0) c = vec3(0.42, 0.24, 0.12) * (0.75 + 0.35 * step(0.5, fract(atan(p.y + b.y * 0.25, p.x + b.x * 0.40) * 1.9)));
			if (m3 < 0.0) { c = w * 0.8; if (abs(q3.x) < 0.2 && q3.y < -0.2) c = vec3(0.08); }
		}
		if (d < 0.24) c = w * (0.85 + 0.35 * step(0.07, d));                     // the edge it has
	} else {
		bool sx = abs(on.x) > 0.5;
		vec2 p = vec2((sx ? op.y : op.x) * (sx ? size.y : size.x), op.z * size.z);
		vec2 g = p / vec2(0.92, 1.12), i = floor(g), f = abs(fract(g) - 0.5);
		c = w * (0.45 + 0.35 * (op.z + 0.5));
		float h = ihash(i + floor(cu.z * 300.0) + (sx ? 40.0 : 0.0) + 13.0 * on.x + 29.0 * on.y);
		if (max(f.x * 0.92, f.y) < 0.30) {
			c = vec3(0.030, 0.055, 0.085) + 0.06 * step(0.72, h);
			rough = 0.25;
			float lit = step(1.0 - mix(0.10, 0.62, night), fract(h * 7.0 + floor(clock * 0.05 + h * 9.0) * 0.31));
			e = mix(vec3(1.0, 0.46, 0.10), mix(vec3(0.95, 0.72, 0.32), vec3(0.25, 0.65, 0.95), step(0.85, h)), step(0.35, h)) * lit * mix(0.35, 0.95, night);
		} else if (f.y > 0.44) c *= 1.25;
	}
	c *= mix(vec3(1.0), vec3(0.13, 0.15, 0.34), night);
	ALBEDO = shown(c);
	EMISSION = shown(e + c * 0.10);
	ROUGHNESS = rough;
	SPECULAR = 0.4;
}
