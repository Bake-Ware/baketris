shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "sub.gdshaderinc"
global uniform vec4 piece_at;
varying vec2 q;
void vertex() { q = VERTEX.xy * 2.0; }
float dot_(vec2 at, float z) { return smoothstep(z, z * 0.3, length(q - at)) * (0.10 + 1.5 * sb_glow(at)); }
void fragment() {                 // the round screen: the beam is the one that goes over the stack
	float r = length(q);
	if (r > 1.0) discard;
	float px = fwidth(q.x) + fwidth(q.y);
	vec3 h = mix(vec3(0.12, 1.0, 0.42), vec3(1.0, 0.16, 0.06), smoothstep(0.35, 0.75, danger_));
	h = mix(h, mix(sb_hue(r * 0.6 - clock * 0.25), vec3(1.0), 0.1), drive_ * 0.8);
	float g = 0.0;
	float a = atan(q.x, q.y);
	g += smoothstep(px, 0.0, abs(fract(r * 4.0 + 0.5) - 0.5) / 4.0 - 0.002) * 0.24;
	g += smoothstep(px, 0.0, min(abs(q.x), abs(q.y)) - 0.002) * 0.20;
	g += smoothstep(px / max(r, 0.1), 0.0, abs(fract(a / 6.28318 * 36.0) - 0.5) / 36.0 * 6.28318 - 0.004) * smoothstep(0.90, 0.92, r) * 0.6;
	float gl = sb_glow(q);
	g += gl * 0.42 + smoothstep(0.015, 0.0, sb_ago(q)) * 0.8 * step(0.03, r);
	// the sea floor, what swims, and the piece itself
	float fl = 0.62 + 0.16 * vnoise(vec2(q.x * 3.0 + clock * 0.05, 2.0)) + 0.06 * vnoise(vec2(q.x * 11.0 + clock * 0.18, 5.0));
	g += smoothstep(0.02, 0.0, abs(-q.y - fl)) * (0.10 + 0.9 * gl) + step(fl, -q.y) * 0.25 * gl * vnoise(q * 40.0);
	float near = 1.0 - 0.72 * danger_;
	for (int i = 0; i < 5; i++) {
		float fi = float(i), an = fi * 2.4 + clock * 0.05 * (fi - 1.7);
		g += dot_(vec2(cos(an), sin(an)) * (0.45 + 0.09 * fi) * near, 0.045 + 0.012 * mod(fi, 2.0));
	}
	vec2 wh = vec2(0.30 + 0.25 * sin(clock * 0.05), 0.42);
	g += dot_(wh, 0.10) + dot_(wh - vec2(0.10, 0.01), 0.08) + dot_(wh - vec2(0.19, -0.02), 0.05);
	vec2 pc = (piece_at.xy - vec2(0.0, 10.0)) / 11.5;
	vec2 pd = abs(q - pc);
	g += smoothstep(px, 0.0, abs(max(pd.x, pd.y) - 0.075) - 0.006) * step(0.03, min(pd.x, pd.y)) * 0.9 + smoothstep(0.035, 0.02, length(pd)) * 1.1;
	if (boom_ < 2.5) g += smoothstep(0.10, 0.0, abs(r - boom_ * 1.3)) * 1.6 * smoothstep(1.1, 0.8, r) + smoothstep(0.08, 0.0, abs(r - boom_ * 0.8)) * 0.8;
	g += (vnoise(q * 90.0 + vec2(clock * 31.0, 0.0)) - 0.4) * 0.05 + smoothstep(0.7, 0.8, vnoise(vec2(q.y * 60.0, clock * 9.0))) * 0.06 * smoothstep(0.0, 0.3, boom_);
	vec3 c = vec3(0.002, 0.018, 0.012) + h * g * (0.9 + 0.12 * beat * heat * 0.5);
	c += vec3(1.0) * max(g - 1.0, 0.0) * 0.5;
	c *= 1.0 - 0.55 * smoothstep(0.6, 1.0, r);
	c += vec3(0.7, 0.9, 1.0) * smoothstep(0.06, 0.0, abs(length(q - vec2(0.08, -0.10)) - 0.93)) * smoothstep(0.4, 0.9, dot(normalize(q + 0.001), vec2(-0.6, 0.8))) * 0.22;
	ALBEDO = shown(max(c, 0.0));
}
