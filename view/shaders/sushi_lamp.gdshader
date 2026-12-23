shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_back;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// a paper lantern: ribs, a flame that moves inside it, a round black mark brushed on it
uniform float seed_ = 0.0;
uniform float drive = 0.0;
uniform float dim = 1.0;
varying vec3 op;
varying vec3 vn;
void vertex() {
	op = VERTEX;
	VERTEX.xz *= 1.0 + 0.035 * abs(sin(VERTEX.y * 14.0));
	vn = normalize(mat3(MODELVIEW_MATRIX) * NORMAL);
}
void fragment() {
	float up = max(vn.z, 0.0);
	float fl = 0.90 + 0.10 * vnoise(vec2(clock * 5.0 + seed_, seed_)) + 0.10 * beat * heat * 0.5 + 0.35 * mood.w;
	float rib = abs(sin(op.y * 14.0));
	vec3 c = mix(vec3(0.42, 0.012, 0.006), vec3(1.0, 0.16, 0.03), pow(up, 1.4));
	c += vec3(0.9, 0.42, 0.08) * exp(-dot(op.xy + vec2(0.0, 0.25), op.xy + vec2(0.0, 0.25)) * 3.0) * 0.55;
	c *= 0.62 + 0.42 * rib;
	vec2 q = op.xy;                                                  // a wave in a ring
	float r = length(q);
	float an = atan(q.y, q.x);
	float ink = smoothstep(0.05, 0.03, abs(r - 0.50)) * step(0.25, vnoise(vec2(an * 2.0 + 3.0, r * 8.0)) + 0.35);
	ink = max(ink, smoothstep(0.05, 0.02, abs(q.y + 0.03 - 0.13 * sin(q.x * 8.0)) - 0.035) * step(r, 0.40));
	c *= 1.0 - 0.88 * ink * step(0.0, op.z);
	c = mix(c, vec3(0.02, 0.010, 0.008), step(0.90, abs(op.y)));
	c *= fl * (1.0 + 0.45 * drive) * dim;
	ALBEDO = shown(c);
}
