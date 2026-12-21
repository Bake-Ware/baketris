shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
#include "common.gdshaderinc"
// a bolt from one end of a quad to the other (y), jagged and forked, another one so many times a second
uniform vec3 col : source_color = vec3(0.6, 0.78, 1.0);
uniform float power = 0.0;
uniform float len = 10.0;              // how long it is, in blocks, and how wide its quad
uniform float wide = 3.0;
uniform float rate = 11.0;
uniform float sway = 0.7;              // how far it strays
uniform float seed_ = 0.0;
float path(float y, float k) {
	float e = min(y, len - y);
	float hold = clamp(e * 0.8, 0.0, 1.0);
	return ((vnoise(vec2(y * 0.45, k)) - 0.5) * 2.0 + (vnoise(vec2(y * 1.7, k + 7.3)) - 0.5) * 0.9 + (vnoise(vec2(y * 6.0, k + 3.1)) - 0.5) * 0.30) * sway * hold;
}
void fragment() {
	float k = floor(clock * rate) * 1.37 + seed_ * 17.0;
	float y = UV.y * len, x = (UV.x - 0.5) * wide;
	float d = abs(x - path(y, k));
	float b = 0.016 / (d * d + 0.010) * 0.55 + exp(-d * 5.0) * 0.30;
	float y0 = len * (0.2 + 0.4 * ihash(vec2(k * 3.0, 5.0))), s = ihash(vec2(k * 3.0, 9.0)) < 0.5 ? -1.0 : 1.0;      // a fork
	float f = (y - y0) / (len * 0.35);
	float d2 = abs(x - path(y0, k) - s * f * wide * 0.4 - (vnoise(vec2(y * 3.0, k + 20.0)) - 0.5) * 0.5);
	b += (0.006 / (d2 * d2 + 0.006)) * 0.5 * step(0.0, f) * (1.0 - smoothstep(0.3, 1.0, f));
	b *= smoothstep(0.5, 0.36, abs(UV.x - 0.5)) * smoothstep(0.0, 0.02, UV.y) * smoothstep(1.0, 0.98, UV.y);
	ALBEDO = (col + 0.35 * min(b, 1.0)) * b * power;
}
