shader_type spatial;
render_mode skip_vertex_transform, shadows_disabled;
#include "shown.gdshaderinc"
#include "bits.gdshaderinc"
global uniform vec4 boom_at;
global uniform vec4 boom_col;
uniform float emis = 0.35;
uniform float metal = 0.1;
uniform float rough = 0.5;
uniform float spin = 10.0;
varying vec3 lit;
mat3 rot(vec3 ax, float a) {
	float s = sin(a), c = cos(a), o = 1.0 - c;
	return mat3(vec3(o * ax.x * ax.x + c, o * ax.x * ax.y + ax.z * s, o * ax.z * ax.x - ax.y * s),
		vec3(o * ax.x * ax.y - ax.z * s, o * ax.y * ax.y + c, o * ax.y * ax.z + ax.x * s),
		vec3(o * ax.z * ax.x + ax.y * s, o * ax.y * ax.z - ax.x * s, o * ax.z * ax.z + c));
}
void vertex() {
	vec3 vel;
	float ag;
	vec3 p = bit_at(MODEL_MATRIX, vel, ag);
	age = ag;
	float sd = MODEL_MATRIX[2].x;
	vec3 ax = normalize(vec3(sin(sd * 91.0), cos(sd * 57.0), sin(sd * 33.0 + 1.0)) + vec3(0.001));
	mat3 r = rot(ax, sd * 6.28 + (now - MODEL_MATRIX[1].x) * spin * (0.4 + sd) * 2.0);
	float s = MODEL_MATRIX[1].y * (1.0 - age * age) * step(age, 0.999);
	vec3 w = p + r * VERTEX * s, n = r * NORMAL;
	vec3 d = boom_at.xyz - w;
	float q = dot(d, d);
	lit = boom_col.rgb * boom_at.w * (0.2 + 0.8 * abs(dot(n, d)) / sqrt(q + 0.01)) / (1.0 + q * 0.012);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
}
void fragment() {
	ALBEDO = COLOR.rgb;
	METALLIC = metal;
	ROUGHNESS = rough;
	EMISSION = COLOR.rgb * (emis + lit);
	ALBEDO = shown(ALBEDO);
	EMISSION = shown(EMISSION);
}
