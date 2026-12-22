shader_type spatial;
render_mode cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// cards in the air: a face and a back
varying flat vec4 inst;
varying vec2 u;
void vertex() {
	inst = INSTANCE_CUSTOM;
	u = UV;
	float T = (clock * 0.5 + heat_t * 0.35) + inst.a * 60.0;
	vec3 w = VERTEX;
	float a = T * (0.7 + inst.b);
	w.yz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * w.yz;
	float b = T * (0.4 + inst.g * 0.5);
	w.xz = mat2(vec2(cos(b), sin(b)), vec2(-sin(b), cos(b))) * w.xz;
	vec3 at = vec3((inst.r - 0.5) * 44.0, mod(inst.g * 30.0 - (clock * 0.9 + heat_t * 0.7) * (0.4 + inst.b * 0.6), 30.0) - 5.0, -4.0 - inst.b * 10.0);
	at.x += sign(at.x) * 6.0 * (1.0 - smoothstep(5.0, 9.0, abs(at.x)));
	at.x += sin(T * 0.6) * 1.2;
	VERTEX = w + at;
	NORMAL = normalize(mat3(vec3(cos(b), 0.0, sin(b)), vec3(0.0, 1.0, 0.0), vec3(-sin(b), 0.0, cos(b))) * vec3(0.0, sin(a), cos(a)));
}
void fragment() {
	vec2 p = (u - 0.5) * vec2(1.0, 1.4) * 2.0;
	vec2 cr = max(abs(p) - vec2(0.82, 1.22), 0.0);
	if (length(cr) > 0.17) discard;
	float bd = step(0.90, abs(p.x)) + step(1.30, abs(p.y));
	vec3 k;
	if (FRONT_FACING) {
		k = vec3(0.92, 0.90, 0.83);
		float red = step(0.5, inst.r * 7.0 - floor(inst.r * 7.0));
		vec3 ink = red > 0.5 ? vec3(0.62, 0.03, 0.06) : vec3(0.03);
		float n = 1.0 + floor(inst.b * 9.0);
		vec2 g = vec2(p.x * 1.4, p.y * (n < 4.0 ? 1.0 : 1.9));
		vec2 f = vec2(g.x - clamp(floor(g.x + 0.5), -0.0 - step(3.5, n), step(3.5, n)), fract(g.y) - 0.5);
		float d = red > 0.5 ? abs(f.x) * 1.2 + abs(f.y) - 0.28 : length(f * vec2(1.0, 0.85)) - 0.22;
		k = mix(k, ink, step(d, 0.0) * step(abs(p.y), 0.95) * step(abs(p.x), 0.75));
	} else {
		vec2 g = fract(p * 4.0) - 0.5;
		float d = abs(abs(g.x) + abs(g.y) - 0.35);
		k = mix(vec3(0.45, 0.02, 0.06), vec3(0.85, 0.70, 0.45), smoothstep(0.10, 0.05, d));
		k = mix(k, vec3(0.92, 0.90, 0.83), min(bd, 1.0));
	}
	ALBEDO = k;
	ROUGHNESS = 0.5;
	EMISSION = k * 0.12;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = shown(ALBEDO);
	EMISSION = shown(EMISSION);
}
