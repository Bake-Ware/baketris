shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// a brass pipe of the well's own
uniform vec3 col_ : source_color = vec3(0.5, 0.35, 0.15);
uniform float bolts = 0.0;
void fragment() {
	vec3 col = lin(col_);
	vec3 n = normalize(NORMAL);
	vec3 r = vec3(2.0 * n.z * n.xy, 0.0);
	float k = abs(r.x) > abs(r.y) ? -r.x : r.y;
	vec3 c = col * (0.18 + 0.62 * smoothstep(-0.9, 0.5, k)) + (col + 0.15) * smoothstep(0.26, 0.04, abs(k - 0.50)) * 0.8 + col * 0.5 * smoothstep(0.2, 0.0, abs(k + 0.85));
	c *= 0.82 + 0.3 * vnoise(UV * vec2(9.0, 60.0));
	if (bolts > 0.5) c = mix(c, col * 1.4 + 0.12, smoothstep(0.34, 0.28, length(fract(vec2(UV.x * 12.0, 0.5)) - 0.5)) * 0.7 * step(abs(n.y), 0.5));
	c += vec3(0.05, 0.30, 0.02) * (0.15 + 0.12 * heat * (0.5 + 0.5 * beat)) * smoothstep(0.2, 0.9, abs(n.x));
	ALBEDO = shown(c);
}
