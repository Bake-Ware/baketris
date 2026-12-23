shader_type spatial;
render_mode cull_back, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// the belt: scales of steel that lap over each other, all going one way
uniform float speed = 0.8;
uniform float fast = 0.5;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = vec2(wp.x - clock * speed - heat_t * fast, (UV.y - 0.5) * 2.0);
	float x = u.x / 1.1 + 0.42 * sqrt(max(1.0 - u.y * u.y, 0.0));
	float f = fract(x);
	vec3 c = mix(vec3(0.10, 0.095, 0.09), vec3(0.24, 0.21, 0.18), smoothstep(0.0, 0.9, f)) * (0.85 + 0.3 * vnoise(vec2(u.x * 3.0, u.y * 40.0)));
	c *= 1.0 - 0.75 * smoothstep(0.10, 0.0, f);
	c += vec3(0.7, 0.42, 0.22) * smoothstep(0.93, 0.99, f) * 0.7;
	c *= 0.75 + 0.35 * smoothstep(1.0, 0.7, abs(u.y));
	ALBEDO = shown(c);
	METALLIC = 0.5;
	ROUGHNESS = 0.4;
}
