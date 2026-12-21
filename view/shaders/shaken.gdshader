shader_type spatial;
#include "common.gdshaderinc"
// what a blast shakes loose from the place: it starts a moment apart, falls, bounces once, lies there, goes
uniform float t = 0.0;
uniform float life = 3.6;
uniform float floor_y = -2.3;
uniform float grav = 26.0;
uniform float drag = 0.0;            // 0 a stone, 3 a leaf or snow
uniform vec3 out_ = vec3(0.0, 2.0, 2.0);       // how it is thrown
uniform vec3 col : source_color = vec3(0.4);
uniform vec3 col2 : source_color = vec3(0.6);
uniform float lit = 0.0;             // its own light
uniform float rough = 0.9;
varying flat vec4 inst;
mat3 turn_(vec3 ax, float a) {
	float s = sin(a), c = cos(a), o = 1.0 - c;
	return mat3(vec3(o * ax.x * ax.x + c, o * ax.x * ax.y + ax.z * s, o * ax.z * ax.x - ax.y * s), vec3(o * ax.x * ax.y - ax.z * s, o * ax.y * ax.y + c, o * ax.y * ax.z + ax.x * s), vec3(o * ax.z * ax.x + ax.y * s, o * ax.y * ax.z - ax.x * s, o * ax.z * ax.z + c));
}
void vertex() {
	inst = INSTANCE_CUSTOM;
	vec3 at = MODEL_MATRIX[3].xyz;
	float u = max(0.0, t - inst.r * 0.35);
	vec3 v = (inst.gba - vec3(0.5, 0.0, 0.3)) * 2.0 * out_ * vec3(1.0, 0.6, 1.0);
	float slow = drag > 0.0 ? (1.0 - exp(-drag * u)) / drag : u;
	vec3 p = at + v * slow;
	float land = 0.0;
	if (drag > 0.0) p.y -= grav / drag * (u - slow) * 0.35;
	else {
		p.y -= 0.5 * grav * u * u;
		float h = at.y - floor_y + max(0.0, v.y) * 0.4;
		float hit = (v.y + sqrt(max(v.y * v.y + 2.0 * grav * (at.y - floor_y), 0.0))) / grav;
		if (u > hit) {
			float w = u - hit, vb = sqrt(2.0 * grav * max(h, 0.0)) * 0.28;
			p = at + v * (hit + (1.0 - exp(-w * 3.0)) * 0.25);
			p.y = floor_y + max(0.0, vb * w - 0.5 * grav * w * w);
			land = smoothstep(0.0, 0.5, w);
		}
	}
	p.y = max(p.y, floor_y);
	float s = step(0.001, u) * smoothstep(life, life - 0.7, t);
	mat3 m = turn_(normalize(inst.gba - 0.5 + vec3(0.01, 0.02, 0.03)), u * (3.0 + inst.r * 7.0) * (1.0 - land * 0.9));
	mat3 mm = mat3(MODEL_MATRIX);
	VERTEX = inverse(mm) * (mm * (m * VERTEX) * s + p - at);
	NORMAL = m * NORMAL;
}
void fragment() {
	vec3 c = mix(col, col2, inst.b);
	ALBEDO = c;
	ROUGHNESS = rough;
	EMISSION = c * lit;
}
