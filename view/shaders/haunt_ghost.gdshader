shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "haunt.gdshaderinc"
uniform float way = 0.0;          // how far they have gone
varying flat vec4 inst;           // rgb seeds, a: 0 one who is always about, else from which OVERDRIVE on
varying vec2 p;
varying float on_;
void vertex() {
	inst = INSTANCE_CUSTOM;
	p = VERTEX.xy * 2.0;
	on_ = inst.a < 0.01 ? 1.0 : smoothstep(inst.a * 0.7, inst.a * 0.7 + 0.25, max(drive_, smoothstep(0.25, 0.6, boom_) * smoothstep(3.5, 2.5, boom_)));
	float w = way * (0.7 + 0.6 * inst.r) + inst.g * 6.28318, side = inst.b < 0.5 ? -1.0 : 1.0;
	vec3 at;
	float lean;
	if (inst.a < 0.01) {                                       // up and down the stairs, through the wall
		at = vec3(side * (15.0 + 6.5 * sin(w * 0.5)), 8.0 + 4.5 * sin(w * 0.31 + inst.r * 9.0), -6.6);
		lean = 0.10 * cos(w * 0.5) * side;
	} else {                                                   // round and round the hall
		float r = 12.0 + 6.5 * inst.r;
		at = vec3(cos(w * 1.4) * r, 10.0 + 9.0 * sin(w * 0.8 + inst.r * 20.0), -4.2 + 3.4 * sin(w * 1.4));
		lean = 0.45 * sin(w * 1.4);
	}
	float z = mix(2.6, 4.6, fract(inst.r * 7.0)) * (0.6 + 0.4 * on_);
	vec2 v = VERTEX.xy * vec2(1.0, 1.35) * z;
	v.x += (0.5 - VERTEX.y) * z * (0.22 * sin(clock * 2.6 + VERTEX.y * 5.0 + inst.g * 9.0) - lean * 1.2);
	VERTEX = at + vec3(v.x * cos(lean) - v.y * sin(lean), v.x * sin(lean) + v.y * cos(lean), 0.0);
	if (on_ < 0.01) VERTEX = vec3(0.0, -90.0, 0.0);
}
void fragment() {
	vec2 q = vec2(abs(p.x), p.y);
	float w = 0.48 + 0.14 * smoothstep(0.2, -0.9, p.y);
	float d = p.y > 0.35 ? length(vec2(p.x, p.y - 0.35)) - 0.48 : q.x - w;
	float hem = -0.78 - 0.10 * sin(p.x * 14.0 + clock * 5.0 + inst.g * 9.0) - p.y;
	d = max(d, hem);
	float arm = length((q - vec2(0.60, 0.02 + 0.10 * sin(clock * 3.0 + inst.r * 9.0))) * vec2(0.62, 1.2)) - 0.17;
	d = min(d, arm);
	vec3 h = mix(vec3(0.30, 0.85, 0.75), vec3(0.45, 0.60, 1.0), inst.g);
	float body = smoothstep(0.03, -0.03, d);
	float a = body * (0.20 + 0.55 * smoothstep(-0.22, 0.0, d)) * smoothstep(-1.0, 0.1, p.y);
	a += exp(-max(d, 0.0) * 9.0) * (1.0 - body) * 0.10 * smoothstep(1.0, 0.7, length(p));
	a += body * 0.12 * (0.5 + 0.5 * sin(p.x * 13.0 + 2.0 * sin(p.y * 3.0 + clock)));
	vec3 c = h * (0.8 + 0.5 * smoothstep(-0.2, 0.0, d));
	float open = 0.5 + 0.5 * sin(clock * 2.0 + inst.r * 30.0);
	float ey = min(length((q - vec2(0.17, 0.42)) * vec2(1.0, 0.70)) - 0.085, length((p - vec2(0.0, 0.10)) * vec2(1.0, 0.60)) - 0.06 - 0.05 * open);
	float f = smoothstep(0.015, -0.015, ey);
	c = mix(c, vec3(0.01, 0.03, 0.04), f);
	a = max(a, f * 0.75);
	ALBEDO = shown(c);
	ALPHA = clamp(a * on_ * (inst.a < 0.01 ? 0.55 : 0.90), 0.0, 1.0);
}
