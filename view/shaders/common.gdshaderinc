global uniform float heat;    // the energy: 0..3, smoothed
global uniform float beat;    // 1 on the beat, falling
global uniform float armed;   // the smash is armed: 0..1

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
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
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
// 1 at a block's edges, 0 in the middle of its faces
float edge_of(vec3 p) {
	vec3 a = abs(p) * 2.0;
	float mx = max(a.x, max(a.y, a.z));
	float mn = min(a.x, min(a.y, a.z));
	return a.x + a.y + a.z - mx - mn;
}
