shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// a big tube: glass over a glowing figure, which changes
uniform float id = 0.0;
uniform float rate = 0.5;
varying vec3 op;
float sg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}
float seven(vec2 p, int n) {                              // of bent wire
	int m[10] = {119, 36, 93, 109, 46, 107, 123, 37, 127, 111};
	int s = m[n];
	float d = 9.0;
	float w = 0.20, h = 0.33;
	if ((s & 1) > 0) d = min(d, sg(p, vec2(-w, h), vec2(w, h)));
	if ((s & 2) > 0) d = min(d, sg(p, vec2(-w, h), vec2(-w, 0.0)));
	if ((s & 4) > 0) d = min(d, sg(p, vec2(w, h), vec2(w, 0.0)));
	if ((s & 8) > 0) d = min(d, sg(p, vec2(-w, 0.0), vec2(w, 0.0)));
	if ((s & 16) > 0) d = min(d, sg(p, vec2(-w, 0.0), vec2(-w, -h)));
	if ((s & 32) > 0) d = min(d, sg(p, vec2(w, 0.0), vec2(w, -h)));
	if ((s & 64) > 0) d = min(d, sg(p, vec2(-w, -h), vec2(w, -h)));
	return d;
}
void fragment() {
	vec2 q = (UV - 0.5) * vec2(1.0, -1.6);
	float t = (clock + heat_t * 1.5) * rate;
	int n = int(mod(floor(t + id * 3.7), 10.0));
	float body = max(abs(q.x) - 0.40, abs(q.y) - 0.72);
	vec2 dm = vec2(max(abs(q.x) - 0.20, 0.0), max(abs(q.y) - 0.52, 0.0));
	float r = length(dm);
	float a = smoothstep(0.215, 0.20, r);
	float d = seven(q * 0.92, n);
	float prev = seven(q * 0.92 + 0.01, int(mod(floor(t + id * 3.7) + 3.0, 10.0)));
	float fl = 0.94 + 0.06 * sin(clock * 41.0 + id * 11.0);
	vec3 k = vec3(1.0, 0.33, 0.05) * (exp(-d * 13.0) * 0.8 + exp(-d * 4.0) * 0.30) + vec3(1.0, 0.75, 0.45) * smoothstep(0.035, 0.018, d) * 1.4;
	k *= fl * (1.0 + 0.4 * beat * heat * 0.5);
	k += vec3(0.07, 0.045, 0.03) * smoothstep(0.03, 0.012, prev);
	vec2 hx = q * 22.0;
	hx.x += 0.5 * mod(floor(hx.y), 2.0);
	vec2 hf = abs(fract(hx) - 0.5);
	k *= 1.0 - 0.22 * smoothstep(0.40, 0.48, max(hf.x, hf.y));
	k += vec3(0.30, 0.34, 0.40) * smoothstep(0.17, 0.21, r) * 0.35;
	k += vec3(0.8, 0.9, 1.0) * smoothstep(0.03, 0.0, abs(q.x + 0.27)) * step(abs(q.y), 0.5) * 0.12;
	if (q.y < -0.60) k = mix(k, vec3(0.05, 0.03, 0.02), 0.7);
	ALBEDO = k * 0.55 + vec3(0.010, 0.008, 0.010);
	ALPHA = a;
	ALBEDO = shown(ALBEDO);
}
