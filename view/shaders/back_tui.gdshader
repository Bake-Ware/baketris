shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float st = step(0.996, ihash(floor(q * 60.0 + vec2(0.0, 0.0)))) * step(0.1, q.y);
	c = vec3(0.10, 0.5, 0.25) * st * (0.6 + 0.4 * sin(clock * 3.0 + q.x * 50.0));
	vec2 col_ = floor(vec2(q.x * 53.0, 0.0));           // rain of characters, when it is hot
	float sp = 0.4 + ihash(col_) * 0.8;
	float y = fract(q.y * 0.5 + clock * sp * 0.35 + ihash(col_ + 3.0));
	c += vec3(0.15, 0.9, 0.35) * pow(y, 7.0) * smoothstep(1.2, 3.0, heat) * step(0.45, ihash(col_ + 9.0)) * 0.6;
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
