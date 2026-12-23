shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// Books that have had enough of the shelf and fly round the room with their covers for wings. custom: a seed, how high, how far, its colour
uniform float up = 0.0;
varying flat vec4 cu;
varying float in_;
varying vec2 uv;
void vertex() {
	cu = INSTANCE_CUSTOM;
	float t = clock * (0.32 + 0.12 * cu.x) + heat_t * 0.05 + cu.x * 40.0;
	float a = t * (cu.x > 0.5 ? 1.0 : -1.0), s = (1.05 + 0.5 * cu.z) * smoothstep(0.0, 0.5, up - 0.3 * cu.x);
	float fl = 0.85 * sin(clock * (6.0 + 2.5 * cu.x) + cu.x * 30.0) + 0.15;
	vec3 v = vec3(VERTEX.x, VERTEX.y, 0.0); float w = abs(v.x);
	uv = VERTEX.xy; in_ = step(0.0, sin(fl));
	v = vec3(sign(v.x) * w * cos(fl), v.y * 1.25, w * sin(fl)) * s;
	v = vec3(v.x, v.z * 0.9 + v.y * 0.35, v.y * 0.9);                                                  // (seen from a little below)
	float dirn = -sin(a) * sign(cu.x - 0.5);
	float b = 0.35 * dirn; v.xy = vec2(v.x * cos(b) - v.y * sin(b), v.x * sin(b) + v.y * cos(b));
	vec3 at = vec3(cos(a) * (16.5 + 6.0 * cu.z), mix(2.0, 23.0, cu.y) + 1.4 * sin(t * 2.3 + cu.z * 9.0) + 0.35 * fl, -5.5 + 1.5 * sin(a));
	VERTEX = v + at;
}
void fragment() {
	vec3 col = cu.w < 0.25 ? vec3(0.62, 0.10, 0.09) : (cu.w < 0.5 ? vec3(0.08, 0.36, 0.25) : (cu.w < 0.75 ? vec3(0.62, 0.36, 0.09) : vec3(0.12, 0.18, 0.46)));
	vec2 a = abs(uv); float e = max(abs(a.x - 0.5) , a.y) ;
	vec3 c = col * (0.65 + 0.5 * in_);
	if (FRONT_FACING) c = a.x < 0.90 && a.y < 0.44 ? vec3(0.92, 0.82, 0.60) * (0.7 + 0.35 * a.x) * (1.0 - 0.35 * step(abs(fract(uv.y * 9.0) - 0.5), 0.14) * step(0.18, a.x) * step(a.x, 0.78)) : c;
	else c = mix(c, vec3(1.0, 0.72, 0.28), smoothstep(0.02, 0.0, abs(e - 0.42)) * 0.9);
	ALBEDO = shown(c);
}
