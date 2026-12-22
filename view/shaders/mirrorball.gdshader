shader_type spatial;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
varying vec3 op;
void vertex() { op = normalize(VERTEX); }
void fragment() {
	float la = asin(clamp(op.y, -1.0, 1.0)) * 9.0, lo = atan(op.z, op.x) * 9.0 * max(0.2, cos(asin(clamp(op.y, -1.0, 1.0))));
	vec2 id = floor(vec2(lo, la)), f = fract(vec2(lo, la)) - 0.5;
	float tile = smoothstep(0.5, 0.42, max(abs(f.x), abs(f.y)));
	float h = hash21(id);
	float gl = pow(max(0.0, sin((clock * 1.5 + heat_t) + h * 40.0)), 10.0);
	ALBEDO = vec3(0.75, 0.77, 0.82) * tile;
	METALLIC = 0.95;
	ROUGHNESS = 0.08 + 0.15 * h;
	EMISSION = (0.5 + 0.5 * cos(6.2832 * (h + vec3(0.0, 0.33, 0.67)))) * tile * (0.10 + gl * (0.9 + 0.5 * heat));
	ALBEDO = shown(ALBEDO);
	EMISSION = shown(EMISSION);
}
