global uniform float heat;    // the energy: 0..3, smoothed
global uniform float beat;    // 1 on the beat, falling
global uniform float armed;   // the smash is armed: 0..1
global uniform float clock;   // the world's clock, seconds: TIME's place, everywhere (it does not roll over in sight)
global uniform float heat_t;  // heat, summed over that clock. A speed that follows the energy is
                              // clock * a + heat_t * b, never clock * (a + b * heat): that would move the
                              // whole past along with it, and the scenery would race (tests/test_clock.gd)
global uniform vec4 mood;      // danger, level (0..1), the held breath, a clear
global uniform vec4 boom_uv;   // a blast: where on the screen, how far its front has come (blocks), how bright

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}
float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}
// the same for whole numbers, exact (no seams where two cells' sums are rounded differently)
float ihash(vec2 p) {
	ivec2 i = ivec2(floor(p)) + 32768;
	uint n = uint(i.x) * 1597334677u ^ uint(i.y) * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 0xffffu) / 65536.0;
}
// value noise out of a texture of those numbers (tools/make_noise.py): one fetch, its bilinear filter
// doing the mixing, where four hashes and three mixes were (they were half of what the scenery cost)
global uniform sampler2D noise_tex : repeat_enable, filter_linear;
float inoise(vec2 p) {
	vec2 i = floor(p), f = p - i;
	return textureLod(noise_tex, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).g;
}
float ifbm(vec2 p) {
	return inoise(p) * 0.55 + inoise(p * 2.03 + 17.1) * 0.28 + inoise(p * 4.1 + 5.3) * 0.17;
}
float vnoise(vec2 p) {
	vec2 i = floor(p), f = p - i;
	return textureLod(noise_tex, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).r;
}
float fbm(vec2 p) {
	float a = 0.5, s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * 2.03 + 17.1;
		a *= 0.5;
	}
	return s;
}
// the two coordinates of the face a point of a block is on, plus a per-face offset
vec2 face_uv(vec3 p, vec3 n) {
	vec3 a = abs(n);
	if (a.z >= a.x && a.z >= a.y) return p.xy + (n.z > 0.0 ? 0.0 : 7.3);
	if (a.x >= a.y) return p.zy + (n.x > 0.0 ? 13.7 : 21.1);
	return p.xz + (n.y > 0.0 ? 31.9 : 43.3);
}
// the two coordinates of the face, -0.5..0.5, x to the right and y up as it is looked at
vec2 face_xy(vec3 p, vec3 n) {
	vec3 a = abs(n);
	if (a.z >= a.x && a.z >= a.y) return vec2(p.x * sign(n.z), p.y);
	if (a.x >= a.y) return vec2(-p.z * sign(n.x), p.y);
	return vec2(p.x, -p.z * sign(n.y));
}
// 1 at a block's edges, 0 in the middle of its faces
float edge_of(vec3 p) {
	vec3 a = abs(p) * 2.0;
	float mx = max(a.x, max(a.y, a.z));
	float mn = min(a.x, min(a.y, a.z));
	return a.x + a.y + a.z - mx - mn;
}
