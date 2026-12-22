shader_type spatial;
render_mode skip_vertex_transform, unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "shown.gdshaderinc"
#include "bits.gdshaderinc"
// a puff that swells and thins; a blast's light goes through it while it lasts. COLOR.a: how thick
global uniform sampler2D noise_tex : repeat_enable, filter_linear;
global uniform vec4 boom_at;
global uniform vec4 boom_col;
uniform float flat_ = 0.0;         // 1: a hard edge (paper, ink, pixels)
varying float lit;
varying flat float sd;
void vertex() {
	vec3 vel;
	float ag;
	vec3 p = bit_at(MODEL_MATRIX, vel, ag);
	age = ag;
	sd = MODEL_MATRIX[2].x;
	float s = MODEL_MATRIX[1].y * (0.35 + 0.65 * (1.0 - pow(1.0 - age, 3.0))) * (1.0 + 0.5 * age) * step(age, 0.999);
	vec3 d = boom_at.xyz - p;
	lit = boom_at.w / (1.0 + dot(d, d) * 0.02);
	float a = sd * 6.28 + (sd - 0.5) * age * 1.5;
	vec2 c = (UV - 0.5) * s;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz + vec3(c.x * cos(a) - c.y * sin(a), c.x * sin(a) + c.y * cos(a), 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 q = UV - 0.5;
	float n = textureLod(noise_tex, UV * 0.022 + sd * 7.3 + vec2(0.0, age * 0.006), 0.0).r * 0.6 + textureLod(noise_tex, UV * 0.05 + sd * 3.1, 0.0).g * 0.4;
	float r = length(q) * 2.0 + (n - 0.5) * 0.9;
	float m = mix(smoothstep(1.0, 0.1, r), step(r, 0.75 - 0.75 * age), flat_);
	float up = 0.72 + 0.4 * n - 0.25 * q.y;
	ALBEDO = COLOR.rgb * up + (COLOR.rgb + 0.15) * boom_col.rgb * lit * 0.8;
	ALPHA = clamp(m * COLOR.a * mix(pow(1.0 - age, 1.4), 1.0, flat_), 0.0, 1.0);
	ALBEDO = shown(ALBEDO);
}
