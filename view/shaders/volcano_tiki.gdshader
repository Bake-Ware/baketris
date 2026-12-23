shader_type spatial;
render_mode cull_back, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "volcano_mask.gdshaderinc"
// a post as tall as three men, faces one over the other, fire in them
uniform vec3 col : source_color = vec3(0.6, 0.3, 0.1);
uniform vec3 col2 : source_color = vec3(0.2, 0.5, 0.5);
uniform float faces = 2.0;
uniform float first = 0.0;            // which face is on top
uniform float fire = 0.3;
varying vec3 op;
varying vec3 on;
varying vec3 rx;
varying vec3 ry;
void vertex() {
	op = VERTEX;
	on = NORMAL;
	vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL) + vec3(0.0001, 0.0, 0.0));
	rx = normalize(mat3(MODELVIEW_MATRIX) * t);
	ry = normalize(mat3(MODELVIEW_MATRIX) * vec3(0.0, 1.0, 0.0));
}
vec2 at_(vec2 p, float f) {
	float i = floor(p.y);
	vec2 q = vec2(p.x, fract(p.y) - 0.5);
	if (abs(q.y) > 0.43) return vec2(0.75 - 0.4 * step(0.465, abs(q.y)), 0.0);
	q.y /= 0.86;
	if (abs(q.x) < 0.5) return face_carved(q, int(mod(f + i * 2.0, 7.0)));
	return band_carved(p.y * 1.0, (abs(q.x) - 1.0) * 1.0, int(mod(f + i * 2.0 + 3.0, 7.0)));
}
void fragment() {
	float an = atan(op.x, op.z);
	vec2 p = vec2(an / 2.3, (op.y + 0.5) * faces);                       // (the mesh is one high)
	vec2 m = at_(p, first);
	float e = 0.012;
	vec2 g = vec2(at_(p + vec2(e, 0.0), first).x - m.x, at_(p + vec2(0.0, e), first).x - m.x) / e;
	float grain = vnoise(vec2(an * 16.0, op.y * 5.0)) * 0.6 + vnoise(vec2(an * 40.0, op.y * 11.0)) * 0.4;
	float i = floor(p.y);
	vec3 wood = mix(vec3(0.10, 0.045, 0.02), vec3(0.34, 0.16, 0.06), grain);
	vec3 c = mix(wood * 1.3, mix(lin(col), lin(col2), mod(i, 2.0)) * (0.55 + 0.6 * grain), 0.62) * mix(0.25, 1.05, smoothstep(0.1, 0.7, m.x));
	float glow = 0.0;
	if (m.y > 0.5) { c = m.y < 1.5 ? vec3(0.82, 0.74, 0.56) * (0.7 + 0.35 * grain) : vec3(0.02, 0.01, 0.01); glow = step(1.5, m.y); }
	if (abs(on.y) > 0.7) { c = wood * (0.7 + 0.6 * abs(fract(length(op.xz) * 9.0) - 0.5)); g = vec2(0.0); glow = 0.0; }
	NORMAL = normalize(NORMAL - (rx * g.x + ry * g.y) * 0.16);
	ALBEDO = shown(c);
	ROUGHNESS = 0.75;
	float fl = 0.7 + 0.3 * vnoise(vec2(clock * 5.0, first + i * 3.0));
	EMISSION = shown(c * 0.12 + mix(vec3(1.0, 0.18, 0.02), vec3(1.0, 0.70, 0.2), clamp(fire * 0.5, 0.0, 1.0)) * glow * fire * fl);
}
