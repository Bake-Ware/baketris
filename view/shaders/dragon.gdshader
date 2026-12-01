shader_type spatial;
render_mode fog_disabled;
#include "common.gdshaderinc"
// scales
uniform vec3 col : source_color = vec3(0.85, 0.10, 0.06);
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	vec2 u = vec2(atan(op.y, op.x) * 2.2, op.z * 3.2);
	u.x += 0.5 * mod(floor(u.y), 2.0);
	vec2 f = vec2(fract(u.x) - 0.5, fract(u.y));
	float s = length(f * vec2(1.0, 0.8));
	float rim = smoothstep(0.06, 0.0, abs(s - 0.50));
	vec3 k = mix(col * (0.35 + 0.65 * s), vec3(1.0, 0.75, 0.25), rim * 0.8);
	ALBEDO = k;
	METALLIC = 0.3;
	ROUGHNESS = 0.35;
	EMISSION = k * (0.35 + 0.15 * heat * beat * 0.5);
}
