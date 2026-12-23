shader_type spatial;
render_mode cull_back, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// Little bears of gum that go for a walk along the counter: they waddle, they give at every step, all out they dance, a blast throws them up.
// INSTANCE_CUSTOM: rgb what they are made of, a a seed.
global uniform vec4 gust;
uniform float lane = 44.0;
uniform float drive = 0.0;
uniform float t = 99.0;                   // since a blast
varying flat vec3 col;
varying vec3 vn;
varying vec3 op;
void vertex() {
	col = INSTANCE_CUSTOM.rgb;
	float s = INSTANCE_CUSTOM.a, ph_ = s * 6.2832;
	float dir = fract(s * 7.31) < 0.62 ? 1.0 : -1.0;
	float w = (clock * (0.9 + 0.35 * fract(s * 5.7)) + heat_t * 0.35);
	float x = MODEL_MATRIX[3].x + dir * w;
	x = mod(x + lane * 0.5, lane) - lane * 0.5;
	float st = w * 5.2 + ph_;                                       // its steps
	vec3 v = VERTEX;
	op = v;
	float leg = step(v.y, 0.62) * sign(v.z);
	v.x += leg * 0.20 * sin(st) * (1.0 - v.y / 0.7) * (1.0 - drive);
	v.y += max(leg * cos(st), 0.0) * 0.12 * (1.0 - drive);
	float sq = 0.075 * sin(st * 2.0) + 0.16 * gust.x * sin(clock * 30.0 + ph_) + drive * 0.20 * (beat - 0.35);
	v.y *= 1.0 - sq;
	v.xz *= 1.0 + 0.55 * sq;
	float roll = mix(0.12 * sin(st), 0.38 * sin(clock * 4.0 + heat_t * 1.6 + floor(s * 3.0) * 2.0), drive);
	float yaw = dir * mix(0.55, 0.0, drive) + (dir < 0.0 ? 3.1416 : 0.0) + drive * (dir < 0.0 ? -1.57 : -1.57);
	float air = clamp(t / (0.75 + 0.3 * fract(s * 3.3)), 0.0, 1.0);
	float hi = 4.0 * air * (1.0 - air) * (3.5 + 3.0 * fract(s * 9.1));
	float spin = air < 1.0 ? air * 6.2832 * (fract(s * 4.4) < 0.5 ? 1.0 : 2.0) : 0.0;
	mat3 rz = mat3(vec3(cos(roll), sin(roll), 0.0), vec3(-sin(roll), cos(roll), 0.0), vec3(0.0, 0.0, 1.0));
	mat3 rx = mat3(vec3(cos(spin), sin(spin), 0.0), vec3(-sin(spin), cos(spin), 0.0), vec3(0.0, 0.0, 1.0));
	mat3 ry = mat3(vec3(cos(yaw), 0.0, sin(yaw)), vec3(0.0, 1.0, 0.0), vec3(-sin(yaw), 0.0, cos(yaw)));
	vec3 mid = vec3(0.0, 0.9, 0.0);
	mat3 m = rx * rz * ry;
	v = rx * (rz * (ry * v) - mid) + mid;
	float sc = length(MODEL_MATRIX[1].xyz);
	vec3 wp = vec3(x, MODEL_MATRIX[3].y + hi + drive * max(sin(clock * 8.0 + heat_t * 3.2 + ph_), 0.0) * 0.35, MODEL_MATRIX[3].z) + v * sc;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	vn = normalize(m * NORMAL);
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * vn);
}
void fragment() {
	vec3 n = normalize(vn);
	float fr = clamp(n.z, 0.0, 1.0);
	float thick = pow(fr, 1.4);
	vec3 c = col * col;
	// a lump of gum with a lamp above and behind it: light at its rims and low down, dark in its middle
	vec3 e = mix(c * 1.25 + col * 0.10, c * c * 0.55 + c * 0.22, thick) * (1.05 - 0.35 * n.y);
	e += col * exp(-pow((op.y - 0.25) * 1.5, 2.0)) * 0.16;
	vec3 h = normalize(vec3(-0.42, 0.68, 0.62));
	float s1 = smoothstep(0.955, 0.985, dot(n, h)), s2 = pow(max(dot(n, normalize(vec3(0.6, 0.1, 0.75))), 0.0), 40.0);
	e += vec3(1.0, 0.95, 0.92) * (s1 * 0.60 + s2 * 0.12);
	e *= 1.0 + 0.4 * drive * beat;
	ALBEDO = shown(c * 0.30);
	EMISSION = shown(e * 0.95);
	ROUGHNESS = 0.2;
	SPECULAR = 0.6;
}
