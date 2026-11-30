shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float power = 2.0;
void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	float m = pow(max(0.0, 1.0 - d.x), 1.5) * max(0.0, 1.0 - d.y * d.y);
	ALBEDO = COLOR.rgb * power * m;
}
