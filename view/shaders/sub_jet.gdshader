shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "sub.gdshaderinc"
varying flat vec4 inst;
varying vec2 q;
void vertex() { inst = INSTANCE_CUSTOM; q = vec2(UV.x, 0.5 - UV.y); }
void fragment() {                 // where a seam gives: water under all that pressure
	float on_ = max(smoothstep(inst.r, inst.r + 0.12, danger_), smoothstep(0.05 + 0.4 * inst.r, 0.15 + 0.4 * inst.r, boom_) * smoothstep(3.2, 2.0, boom_));
	if (on_ < 0.02) discard;
	float x = q.x / max(on_, 0.05);
	float yc = 0.42 - 0.75 * x * x, w = 0.02 + 0.22 * x;
	float d = (q.y - yc) / w;
	float st = vnoise(vec2(x * 7.0 - clock * 11.0, d * 3.0 + inst.g * 40.0)) * 0.6 + vnoise(vec2(x * 17.0 - clock * 19.0, d * 7.0 + inst.g * 20.0)) * 0.5;
	float a = smoothstep(1.0, 0.1, abs(d)) * smoothstep(0.35 + 0.45 * x, 0.75 + 0.3 * x, st + 0.45 * exp(-x * 5.0)) * smoothstep(1.0, 0.7, x) * on_;
	ALBEDO = shown(mix(vec3(0.45, 0.80, 0.90), vec3(1.0), exp(-x * 4.0)) * (0.55 + 0.6 * sb_power() * 0.5));
	ALPHA = clamp(a, 0.0, 1.0) * 1.0;
}
