shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// a wall of sets: each shows something else, and changes on the beat
varying flat vec4 inst;
varying vec3 op;
varying vec3 on;
void vertex() { inst = INSTANCE_CUSTOM; op = VERTEX; on = NORMAL; }
void fragment() {
	vec2 p = op.xy * 2.0;
	float m = max(abs(p.x), abs(p.y));
	float scr = smoothstep(0.86, 0.82, length(pow(abs(p), vec2(7.0))));
	float T = clock + heat_t * 0.5;
	float ch = floor(inst.a * 9.0 + floor(clock * 0.25 + heat_t * 0.12 + inst.r * 7.0) * (3.0 + floor(inst.g * 4.0)));
	int c_ = int(mod(ch, 9.0));
	vec2 s = p;
	vec3 k;
	float hue = fract(inst.b + T * 0.03);
	vec3 a = 0.5 + 0.5 * cos(6.2832 * (hue + vec3(0.0, 0.33, 0.67)));
	vec3 b = 0.5 + 0.5 * cos(6.2832 * (hue + 0.42 + vec3(0.0, 0.33, 0.67)));
	if (c_ == 0) { float i = floor((s.x * 0.5 + 0.5) * 7.0); k = vec3(step(0.5, fract(i * 0.25 + 0.6)), step(i, 3.5), step(0.5, fract(i * 0.5 + 0.6))); k *= 0.8; }
	else if (c_ == 1) { float an = atan(s.y, s.x), r = length(s); k = mix(a, b, step(0.5, fract(an * 0.955 + 1.2 / (r + 0.15) + T * 0.6))); }
	else if (c_ == 2) { float g = ihash(floor(s * 30.0) + floor(T * 24.0) * 17.0); k = vec3(g * 0.8); }
	else if (c_ == 3) { float y = 0.45 * sin(s.x * 7.0 + T * 4.0) * (0.4 + beat); k = vec3(0.02, 0.06, 0.04) + vec3(0.2, 1.0, 0.5) * smoothstep(0.12, 0.0, abs(s.y - y)); }
	else if (c_ == 4) { float pl = sin(s.x * 4.0 + T) + sin(s.y * 5.0 - T * 1.3) + sin(length(s) * 6.0 - T * 2.0); k = 0.5 + 0.5 * cos(pl * 1.5 + vec3(0.0, 2.1, 4.2)); }
	else if (c_ == 5) { float e = floor((s.x * 0.5 + 0.5) * 8.0); float h = 0.2 + 0.7 * abs(sin(T * 3.0 + e * 1.7)) * (0.5 + 0.5 * beat); k = s.y * 0.5 + 0.5 < h && fract((s.x * 0.5 + 0.5) * 8.0) < 0.8 ? mix(vec3(0.1, 0.9, 0.3), vec3(1.0, 0.2, 0.1), s.y * 0.5 + 0.5) : vec3(0.02); }
	else if (c_ == 6) { vec2 z = vec2(s.x, 0.6 / (s.y + 1.15)); k = mix(a, vec3(0.02), mod(floor(z.x * z.y * 4.0) + floor(z.y * 3.0 - T * 2.0), 2.0)); }
	else if (c_ == 7) { float sh = length(s - vec2(0.0, 0.18)) < 0.34 || (abs(s.x) < 0.5 - 0.25 * s.y && s.y < -0.12) ? 1.0 : 0.0; k = mix(a, vec3(0.0), sh); k = mix(k, b, sh * step(0.5, fract(s.y * 8.0 - T * 2.0))); }
	else { k = mix(a, b, step(0.0, sin(length(s - vec2(sin(T), cos(T * 1.3)) * 0.4) * 22.0) * sin(length(s + vec2(cos(T * 0.8), sin(T)) * 0.4) * 22.0))); }
	k *= 0.85 + 0.15 * step(0.5, fract(s.y * 22.0));
	float off = step(0.93, ihash(vec2(ch, inst.r * 50.0)));
	k *= 1.0 - off * 0.9;
	vec3 shell = mix(vec3(0.035, 0.035, 0.045), vec3(0.10, 0.10, 0.12), step(0.5, inst.g)) * (0.7 + 0.5 * on.y);
	ALBEDO = on.z > 0.5 ? mix(shell, k * (0.42 + 0.14 * heat + 0.22 * beat * heat * 0.4), scr) : shell * 0.6;
	ALBEDO = shown(ALBEDO);
}
