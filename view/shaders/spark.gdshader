shader_type spatial;
render_mode skip_vertex_transform, unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "shown.gdshaderinc"
#include "bits.gdshaderinc"
uniform float power = 2.0;
void vertex() {
	vec3 vel;
	float ag;
	vec3 p = bit_at(MODEL_MATRIX, vel, ag);
	age = ag;
	float s = MODEL_MATRIX[1].y * (1.0 - age * age) * step(age, 0.999);
	vec3 v = (VIEW_MATRIX * vec4(vel, 0.0)).xyz;          // drawn out the way it goes, facing the eye
	float sp = length(v.xy);
	vec2 y = v.xy / (sp + 0.0001);
	vec2 x = vec2(y.y, -y.x);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	vec2 c = UV - 0.5;
	VERTEX.xy += x * c.x * s + y * c.y * (s + sp * 0.028 * (1.0 - age));
}
void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	float m = pow(max(0.0, 1.0 - d.x), 1.5) * max(0.0, 1.0 - d.y * d.y);
	ALBEDO = COLOR.rgb * power * m;
	ALBEDO = shown(ALBEDO);
}
