shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "haunt.gdshaderinc"
uniform int what = 0;             // 0 mist over the floor, 1 a cobweb in its corner
varying vec2 uv_;
varying vec2 wp;
void vertex() { uv_ = vec2(UV.x, 1.0 - UV.y); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy; }
void fragment() {
	if (what == 0) {
		float n = vnoise(vec2(wp.x * 0.25 + clock * 0.16, wp.y * 0.7 - clock * 0.05)) * 0.6 + vnoise(vec2(wp.x * 0.6 - clock * 0.22, wp.y * 1.3)) * 0.4;
		float a = smoothstep(0.20 + 0.75 * uv_.y, 0.75 + 0.55 * uv_.y, n + 0.30 + 0.25 * mood.x) * (1.0 - uv_.y);
		vec3 l = vec3(0.10, 0.18, 0.20) + hm_fire() * 0.22 * hm_lit(0.2) * exp(-pow((abs(wp.x) - 17.5) * 0.22, 2.0)) + vec3(0.6, 0.75, 0.9) * bolt * 0.5 + vec3(0.05, 0.40, 0.22) * danger_ * 0.6;
		ALBEDO = shown(l);
		ALPHA = clamp(a * 0.50, 0.0, 1.0);
	} else {                                                     // from the corner (0, 0 of uv_) outwards
		float r = length(uv_), a = atan(uv_.y, uv_.x) / 1.5708;
		float sg = 6.0, k = a * sg, f = abs(fract(k) - 0.5);
		float th = smoothstep(0.010 / max(r, 0.05), 0.0, (0.5 - f) / sg * 1.57 );
		float sag = r + 0.09 * (0.25 - f * f) * 4.0 * r * -0.35;
		float ri = abs(fract(sag * 8.0 + 0.2 * sin(floor(k) * 3.0)) - 0.5) / 8.0;
		float w = max(smoothstep(0.006, 0.0, abs((0.5 - f) / sg * 1.5708 * r) - 0.001), smoothstep(0.007, 0.001, ri) * smoothstep(0.10, 0.2, r));
		w *= smoothstep(0.98, 0.80, r + 0.12 * sin(floor(k) * 5.0)) + 0.0 * th;
		vec3 l = vec3(0.30, 0.38, 0.42) + vec3(0.7, 0.9, 1.0) * bolt + hm_fire() * 0.15;
		ALBEDO = shown(l);
		ALPHA = clamp(w * 0.55, 0.0, 1.0);
	}
}
