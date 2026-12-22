shader_type spatial;
render_mode unshaded;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
void fragment() {
	vec2 p = UV - 0.5;
	float n = fbm(vec2(UV.x * 5.0, UV.y * 3.0 + (clock * 0.6 + heat_t * 0.8)));
	float coil = smoothstep(0.03, 0.0, abs(fract(UV.y * 5.0) - 0.5) - 0.02);
	vec3 c = mix(vec3(0.35, 0.06, 0.01), vec3(1.0, 0.55, 0.12), n * (0.5 + 0.2 * heat)) * (0.6 + 0.4 * heat + 0.2 * beat);
	c += vec3(1.0, 0.3, 0.05) * coil * (0.5 + 0.4 * heat);
	c *= 1.0 - smoothstep(0.35, 0.5, max(abs(p.x), abs(p.y)));
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
