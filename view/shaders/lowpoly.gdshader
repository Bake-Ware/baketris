shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "common.gdshaderinc"
// flat old polygons: light at the corners, a few texels of noise, corners on whole places, and fog
uniform vec3 a : source_color = vec3(0.4, 0.3, 0.2);
uniform vec3 b : source_color = vec3(0.2, 0.15, 0.1);
uniform vec3 fog_col : source_color = vec3(0.2, 0.16, 0.22);
uniform float near_ = 24.0;
uniform float far_ = 62.0;
uniform float tex = 1.0;
uniform float emis = 0.0;
varying float lit;
varying float dep;
varying vec3 op;
varying vec3 on;
void vertex() {
	vec3 wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	op = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	on = wn;
	lit = 0.30 + 0.75 * clamp(dot(wn, normalize(vec3(-0.5, 0.75, 0.45))), 0.0, 1.0);
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	dep = -v.z;
	vec4 p = PROJECTION_MATRIX * v;
	vec2 gr = vec2(160.0, 100.0);
	p.xy = floor(p.xy / p.w * gr + 0.5) / gr * p.w;
	POSITION = p;
}
void fragment() {
	vec3 an = abs(on);
	vec2 u = an.z > max(an.x, an.y) ? op.xy : an.x > an.y ? op.zy : op.xz;
	float n = ihash(floor(u * 2.5 * tex));
	float n2 = ihash(floor(u * 0.6 * tex) + 7.0);
	vec3 k = mix(b, a, n * 0.55 + n2 * 0.45) * lit * (1.0 + emis * (0.5 + 0.5 * beat));
	ALBEDO = mix(k, fog_col * (1.0 + 0.25 * heat), smoothstep(near_, far_, dep));
}
