shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// the helper's face, a round screen: two eyes that blink, go wide near the top, laugh all out
uniform vec3 mood_ = vec3(0.0);
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float r = length(p);
	if (r > 1.0) discard;
	vec3 c = mix(vec3(0.004, 0.014, 0.026), vec3(0.012, 0.045, 0.075), 1.0 - r);
	float f = fract(clock * 0.23), blink = smoothstep(0.035, 0.0, abs(f - 0.5) ) + smoothstep(0.03, 0.0, abs(f - 0.58));
	vec2 e = vec2(abs(p.x) - 0.34, p.y - 0.06);
	float open_ = mix(0.27, 0.38, mood_.x) * (1.0 - 0.92 * clamp(blink, 0.0, 1.0));
	float laugh = clamp(mood_.y + mood_.z, 0.0, 1.0) * (1.0 - mood_.x);
	float eye = smoothstep(0.03, -0.03, max(length(e / vec2(1.0, max(open_, 0.03) / 0.20)) - 0.20, -(length(vec2(e.x, e.y + 0.36 * laugh + (1.0 - laugh) * 2.0)) - 0.32)));
	float mouth = smoothstep(0.035, 0.0, abs(length(p - vec2(0.0, 0.02 + 0.9 * mood_.x * -1.0)) - 0.52)) * step(mood_.x > 0.5 ? -0.55 : -2.0, p.y) * step(p.y, -0.34) * step(abs(p.x), 0.30);
	vec3 g = mix(vec3(0.12, 0.85, 1.0), vec3(1.0, 0.28, 0.08), mood_.x);
	c += g * (eye * 1.1 + mouth * 0.7) * (0.85 + 0.15 * step(0.5, fract(p.y * 16.0)));
	c += g * 0.12 * exp(-length(e) * 4.0);
	c += vec3(0.8, 0.95, 1.0) * smoothstep(0.05, 0.0, abs(length(p - vec2(0.12, -0.14)) - 0.98)) * smoothstep(0.2, 0.8, dot(p, normalize(vec2(-0.6, 0.8)))) * 0.35;
	c = mix(c, vec3(0.02), smoothstep(0.93, 0.97, r));
	ALBEDO = shown(c * 1.7);
}
