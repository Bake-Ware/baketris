shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float st = floor(clock * 8.0);
	float n = ifbm(q * 3.0 + floor(st * 0.25) * 0.3);
	c = mix(vec3(0.62, 0.80, 0.86), vec3(0.20, 0.48, 0.74), clamp(q.y * 0.6 + 0.35 + (n - 0.5) * 0.35, 0.0, 1.0));
	float sw = sin((q.y + ifbm(q * 1.7) * 0.4) * 60.0 + ifbm(q * 6.0) * 6.0);       // smeared on with a thumb
	c *= 0.96 + 0.035 * sw;
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
