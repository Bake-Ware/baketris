shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// blocks of flats a mile high, signs on them
varying flat vec4 inst;
varying flat vec3 sc;
varying vec3 op;
varying vec3 on;
varying float dep;
void vertex() {
	inst = INSTANCE_CUSTOM;
	sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	op = VERTEX * sc;
	on = NORMAL;
	dep = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() {
	vec2 u = abs(on.z) > 0.5 ? op.xy : op.zy;
	float w = abs(on.z) > 0.5 ? sc.x : sc.z;
	vec2 g = u * vec2(2.0, 1.5);
	vec2 id = floor(g) + floor(inst.a * 90.0) * 5.0;
	vec2 f = fract(g) - 0.5;
	float h = ihash(id);
	vec3 k = mix(vec3(0.012, 0.016, 0.030), vec3(0.030, 0.030, 0.050), inst.r);
	k *= 0.7 + 0.5 * step(0.08, abs(fract(u.y * 0.35) - 0.5));
	float win = step(abs(f.x), 0.30) * step(abs(f.y), 0.24) * step(0.66, h);
	k += mix(vec3(0.20, 0.65, 0.80), vec3(0.95, 0.60, 0.30), step(0.5, fract(h * 13.0))) * win * 0.45 * (0.6 + 0.4 * fract(h * 7.0));
	// a sign down its face
	float has = step(0.45, inst.g) * step(0.5, abs(on.z));
	float sx = (u.x / w) - (inst.b - 0.5) * 0.4;
	float in_ = step(abs(sx), 0.17) * step(abs(u.y / sc.y - 0.10), 0.26) * has;
	vec3 sc_ = 0.5 + 0.5 * cos(6.2832 * (inst.b * 2.0 + vec3(0.0, 0.33, 0.67)));
	sc_ = mix(sc_, vec3(1.0, 0.08, 0.50), step(0.5, inst.r) * 0.6);
	vec2 sg = vec2(sx / 0.34 + 0.5, fract(u.y * 0.62));
	float rw = floor(u.y * 0.62);
	vec2 px = floor(sg * vec2(7.0, 7.0));
	float gly = step(0.46, ihash(px + rw * 11.0 + floor(inst.a * 99.0))) * step(0.5, px.x) * step(px.x, 5.5) * step(0.5, px.y) * step(px.y, 5.5);
	gly = max(gly, step(5.5, px.y) * 0.0);
	float flick = step(0.08, fract(sin(floor(clock * 8.0 + inst.a * 50.0) * 7.1) * 91.7));
	k = mix(k, sc_ * (0.08 + 1.0 * gly * flick) * (0.8 + 0.2 * heat * 0.5 + 0.35 * beat * heat * 0.4), in_);
	float ed = step(0.17, abs(sx)) * step(abs(sx), 0.185) * step(abs(u.y / sc.y - 0.10), 0.27) * has;
	k += sc_ * ed * 0.8;
	vec3 fog = mix(vec3(0.16, 0.02, 0.12), vec3(0.02, 0.09, 0.13), smoothstep(-8.0, 22.0, op.y));
	ALBEDO = mix(k, fog, smoothstep(14.0, 70.0, dep) * 0.88);
	ALBEDO = shown(ALBEDO);
}
