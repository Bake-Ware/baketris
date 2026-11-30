shader_type spatial;
render_mode unshaded, cull_disabled;
#include "common.gdshaderinc"
uniform vec3 col : source_color = vec3(0.5);
uniform float seed_ = 0.0;
uniform float amp = 0.3;
uniform float freq = 3.0;
uniform float folds = 1.0;
float ridge(float x) {
	float y = 0.0, a = 1.0;
	for (int i = 0; i < 4; i++) {
		y += a * abs(fract(x * freq + seed_ * (1.7 + float(i))) - 0.5) * 2.0;
		x = x * 2.03 + 0.37; a *= 0.45;
	}
	return y / 1.8;
}
void fragment() {
	float top = 1.0 - amp + amp * ridge(UV.x) - 0.02;
	float y = 1.0 - UV.y;
	if (y > top) discard;
	float d = top - y;
	float fib = vnoise(UV * vec2(900.0, 120.0)) * 0.5 + vnoise(UV * vec2(160.0, 500.0)) * 0.5;
	float crease = sin((UV.x * 40.0 + UV.y * 13.0 * (ridge(UV.x) - 0.5)) + seed_);
	vec3 c = mix(col, mix(col, vec3(0.85, 0.16, 0.10), 0.45), clamp(heat / 3.0, 0.0, 1.0));
	c *= 0.90 + 0.10 * fib;
	c *= 1.0 + 0.05 * folds * sign(crease);
	c = mix(vec3(0.97, 0.93, 0.85), c, smoothstep(0.0, 0.012, d));                         // the cut edge
	c *= mix(0.72, 1.0, smoothstep(0.0, 0.5, d + 0.35));
	ALBEDO = c;
}
