shader_type spatial;
render_mode unshaded;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
varying flat vec4 inst;
varying flat float hgt;
varying vec3 on;
void vertex() {
	inst = INSTANCE_CUSTOM;
	vec2 c = inst.xy;
	float t = clock * 0.6 + heat_t * 0.7;
	float w = sin(c.x * 0.45 + t) + sin(c.y * 0.6 - t * 1.3) + sin((c.x + c.y) * 0.3 + t * 0.7) + sin(length(c - vec2(0.0, 4.0)) * 0.7 - t * 2.0);
	hgt = floor(w * 2.0) / 2.0;
	on = NORMAL;
	float clear_ = smoothstep(4.0, 11.0, abs(c.x * 1.42));      // flat behind the well
	VERTEX.z += hgt * (0.35 + 0.16 * heat + 0.15 * beat) * (0.25 + 0.75 * clear_);
}
void fragment() {
	vec3 a = mix(vec3(0.02, 0.10, 0.22), vec3(0.16, 0.03, 0.22), step(0.0, hgt));
	a = mix(a, vec3(0.03, 0.30, 0.28), step(1.5, hgt));
	a = mix(a, vec3(0.45, 0.10, 0.22), step(2.0, hgt) * step(0.5, heat));
	float side = on.z > 0.5 ? 1.0 : 0.45;
	float d = floor(UV.x * 4.0) + floor(UV.y * 4.0);
	ALBEDO = a * side * (0.8 + 0.2 * mod(d, 2.0)) * (0.55 + 0.35 * heat + 0.25 * beat);
	ALBEDO = shown(ALBEDO);
}
