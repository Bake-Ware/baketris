shader_type spatial;
render_mode skip_vertex_transform, unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "bits.gdshaderinc"
// flat lights in the well's plane, thrown like the rest (view/bits.gd), the throw's "speed" their half
// size: 0 along the faces that touched as a piece landed; 1 a row as it goes; 2 the air a hard drop
// came through; 3 the same for a smash, burning
global uniform sampler2D noise_tex : repeat_enable, filter_linear;
varying flat float kind;
varying flat vec2 half_;
void vertex() {
	vec3 vel;
	float ag;
	bit_at(MODEL_MATRIX, vel, ag);
	age = ag;
	kind = floor(MODEL_MATRIX[2].x + 0.5);
	vec2 h = MODEL_MATRIX[0].xy;
	if (kind == 1.0) h *= vec2(1.0 + 0.6 * age, 1.0 - age * 0.96);
	if (kind == 0.0) h *= vec2(1.0) + vec2(0.10, 1.4) * age;
	half_ = h;
	vec3 p = MODEL_MATRIX[3].xyz + vec3((UV.x - 0.5) * 2.0 * h.x, (0.5 - UV.y) * 2.0 * h.y, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz * step(age, 0.999);
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float m;
	if (kind == 0.0) {
		vec2 e = 1.0 - abs(q);
		float core = half_.x > half_.y ? e.y : e.x, along = half_.x > half_.y ? e.x : e.y;
		m = (pow(core, 3.0) * 1.2 + step(0.82, core) * 1.6) * smoothstep(0.0, 0.12, along) * pow(1.0 - age, 1.6);
	} else if (kind == 1.0) {
		m = (1.0 - q.y * q.y) * (1.0 - age) * smoothstep(1.0, 0.7, abs(q.x));
	} else if (kind == 2.0) {
		float st = textureLod(noise_tex, vec2(UV.x * half_.x * 0.09 + MODEL_MATRIX[3].x * 0.1, UV.y * 0.02), 0.0).r;
		m = pow(UV.y, 2.2) * (0.35 + 0.9 * st) * (1.0 - age) * (1.0 - age) * smoothstep(1.0, 0.75, abs(q.x));
	} else {
		float up = (0.5 - q.y * 0.5) * half_.y * 2.0;
		vec2 p = vec2(q.x * half_.x * 0.8 + MODEL_MATRIX[3].x, -up * 0.32 + now * 9.0);
		float n = textureLod(noise_tex, p / 256.0 * 2.0, 0.0).r * 0.6 + textureLod(noise_tex, p / 256.0 * 5.0, 0.0).g * 0.4;
		float body = smoothstep(1.0, 0.2, abs(q.x) + (n - 0.5) * 0.9 + age * 0.55);
		float h = smoothstep(half_.y * 2.0 * (1.0 - age * 0.3), 0.0, up);
		m = body * (0.35 + 1.5 * n * n) * h * (1.0 - age) * 1.6;
		ALBEDO = mix(COLOR.rgb, vec3(1.0, 0.75, 0.35), clamp(m - 0.5, 0.0, 1.0)) * m;
	}
	if (kind < 3.0) ALBEDO = COLOR.rgb * m;
	ALBEDO = shown(ALBEDO);
}
