// what the full-screen passes share
global uniform float heat;
global uniform float beat;
global uniform float armed;
float ph(vec2 p) {
	ivec2 i = ivec2(floor(p)) + 32768;
	uint n = uint(i.x) * 1597334677u ^ uint(i.y) * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 0xffffu) / 65536.0;
}
float pn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(ph(i), ph(i + vec2(1, 0)), f.x), mix(ph(i + vec2(0, 1)), ph(i + vec2(1, 1)), f.x), f.y);
}
float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
// 4x4 ordered dither, -0.5..0.5
float bayer(vec2 p) {
	ivec2 i = ivec2(int(p.x) & 3, int(p.y) & 3);
	int m = i.x ^ i.y;
	int v = ((m & 1) << 3) | ((i.y & 1) << 2) | ((m & 2)) | ((i.y & 2) >> 1);
	return (float(v) + 0.5) / 16.0 - 0.5;
}
// a cell's colour, from four places in it (thin lines stay)
vec3 cell(sampler2D t, vec2 at, vec2 sz) {
	vec2 o = sz * 0.24;
	return 0.25 * (textureLod(t, at + o, 0.0).rgb + textureLod(t, at - o, 0.0).rgb + textureLod(t, at + vec2(o.x, -o.y), 0.0).rgb + textureLod(t, at + vec2(-o.x, o.y), 0.0).rgb);
}
// 1 in the well (and a little round it), 0 elsewhere
uniform vec4 well = vec4(0.36, 0.05, 0.64, 0.97);
uniform vec4 wells[8];                 // a table's wells (nwells of them): then these, not well
uniform int nwells = 0;
float in_well(vec2 uv, float soft) {
	if (nwells > 0) {
		float k = 0.0;
		for (int i = 0; i < nwells; i++) {
			vec2 d = max(wells[i].xy - uv, uv - wells[i].zw) * vec2(1.6, 1.0);
			k = max(k, 1.0 - smoothstep(0.0, soft, max(d.x, d.y)));
		}
		return k;
	}
	vec2 d = max(well.xy - uv, uv - well.zw) * vec2(1.6, 1.0);
	return 1.0 - smoothstep(0.0, soft, max(d.x, d.y));
}
// ... and in the panels beside it
uniform vec4 hold_r = vec4(0.0);
uniform vec4 next_r = vec4(0.0);
float in_play(vec2 uv, float soft) {
	vec2 a = max(hold_r.xy - uv, uv - hold_r.zw);
	vec2 b = max(next_r.xy - uv, uv - next_r.zw);
	return max(in_well(uv, soft), max(step(max(a.x, a.y), 0.0), step(max(b.x, b.y), 0.0)));
}
