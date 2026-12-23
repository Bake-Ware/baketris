shader_type spatial;
render_mode cull_back, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// The guests: mugs with faces, on both sides of the long tables. They sway arm in arm and sing; all out they jump, and foam runs down them.
// INSTANCE_CUSTOM: x a seed, y how light its beer, z which way it looks, w its size
uniform float jump = 0.0;
uniform float drive = 0.0;
uniform float cheer = 0.0;            // a row has gone, or four
varying flat vec4 who;
varying flat float part;
varying flat float sing;
varying vec3 op;
varying vec3 on;
void vertex() {
	who = INSTANCE_CUSTOM;
	part = floor(UV2.x * 20.0 + 0.5);
	op = VERTEX;
	on = NORMAL;
	vec3 v = VERTEX;
	if (part > 2.5) v.xz += 0.03 * sin(v.zx * 21.0 + who.x * 30.0);
	float sw = sin(clock * 1.9 + heat_t * 0.35 + floor(who.z * 7.0) * 0.4) * (0.10 + 0.05 * drive);
	sing = clamp(0.15 + 0.5 * beat + 0.6 * drive * (0.5 + 0.5 * sin(clock * 9.0 + who.x * 20.0)) + cheer, 0.0, 1.0);
	float y = v.y + 0.46, up = abs(sin(clock * 5.2 + heat_t * 0.5 + who.x * 6.28)) * (0.35 * drive + 0.5 * cheer) + 0.05 * beat;
	float sq = 1.0 - 0.10 * beat * (1.0 - drive);
	v.y = y * sq - 0.46;
	v.xz /= sqrt(sq);
	v.x += y * sw;
	v.y += up - y * y * abs(sw) * 0.1 + jump * (0.4 + who.x) * 1.2;
	VERTEX = v;
}
float disc(vec2 p, vec2 c, vec2 r, float px) { return smoothstep(px, -px, (length((p - c) / r) - 1.0) * min(r.x, r.y)); }
void fragment() {
	vec3 n = normalize(on);
	float px = fwidth(op.x) + fwidth(op.y) + 0.0004, a = atan(op.x + 0.055, op.z), t = (op.y + 0.455) / 0.79;
	float lit = clamp(0.5 - 0.4 * n.x + 0.35 * n.y, 0.0, 1.0);
	vec3 beer_ = mix(vec3(0.38, 0.085, 0.006), vec3(0.95, 0.36, 0.010), who.y), c;
	float brew = fract(who.x * 37.0);                                 // light, amber, dark, and one with cherries in it
	if (brew < 0.28) beer_ = mix(vec3(0.17, 0.045, 0.018), vec3(0.26, 0.075, 0.025), who.y); else if (brew < 0.52) beer_ = mix(vec3(0.92, 0.58, 0.13), vec3(1.0, 0.72, 0.24), who.y); else if (brew < 0.70) beer_ = mix(vec3(0.50, 0.030, 0.030), vec3(0.72, 0.06, 0.05), who.y);
	vec3 e = vec3(0.0);
	vec3 foam = mix(vec3(0.42, 0.24, 0.11), vec3(0.95, 0.76, 0.50), lit) * (0.86 + 0.2 * vnoise(op.xy * 16.0 + who.x * 9.0));
	if (part > 2.5) { c = foam; e = c * 0.08; }
	else if (part > 1.5) { c = beer_ * 0.75; e = c * 0.10; }
	else {
		c = beer_ * (0.55 + 0.65 * lit);
		vec2 q = vec2(a * 0.36 - (who.z - 0.5) * 0.10, op.y + 0.06);
		vec2 g = vec2(a * 6.0, op.y * 15.0 - clock * (0.5 + 0.5 * who.x) - heat_t * 0.2), i = floor(g);
		float h = ihash(i + floor(who.x * 90.0));
		c += vec3(1.0, 0.8, 0.4) * step(0.6, h) * smoothstep(0.24, 0.12, length(fract(g) - 0.5)) * 0.25;
		e = c * 0.22;
		float shut = smoothstep(0.92, 0.96, fract(clock * 0.21 + who.x * 3.0)), hap = step(0.55, max(cheer, drive * step(0.4, who.x)));
		vec2 ey = vec2(abs(q.x) - 0.10, q.y - 0.04);
		float w = disc(ey, vec2(0.0), vec2(0.062, 0.078 * (1.0 - 0.9 * shut)), px);
		float pu = w * disc(ey, vec2(0.0, -0.005), vec2(0.034, 0.046), px);
		float arc = smoothstep(px, -px, abs(length(ey + vec2(0.0, 0.03)) - 0.06) - 0.014) * step(-0.02, ey.y);
		vec3 ink = vec3(0.035, 0.012, 0.010) + (brew < 0.28 ? vec3(0.90, 0.66, 0.42) * step(0.55, hap) : vec3(0.0));
		if (hap > 0.5) c = mix(c, ink, arc);
		else c = mix(mix(c, vec3(1.0, 0.95, 0.88), w), ink, pu);
		float mo = disc(q, vec2(0.0, -0.125), vec2(0.060 + 0.02 * sing, 0.014 + 0.062 * sing), px);
		c = mix(c, vec3(0.16, 0.015, 0.02), mo);
		c = mix(c, vec3(0.85, 0.16, 0.16), mo * disc(q, vec2(0.0, -0.170), vec2(0.045, 0.030), px));
		c = mix(c, vec3(1.0, 0.25, 0.16), 0.5 * smoothstep(0.075, 0.03, length(vec2(abs(q.x) - 0.20, q.y + 0.07))));
		e *= 1.0 - max(max(w, mo), arc * hap);
		float gx = a * 2.6 + who.x * 11.0, gh = ihash(vec2(floor(gx), floor(who.x * 50.0)));
		float x = (fract(gx) - 0.5) / 0.42, dr = (0.05 + 0.05 * gh + drive * 0.45 * gh * step(0.25, abs(q.x))) * sqrt(max(1.0 - x * x, 0.0));
		float fo = smoothstep(-px, px, op.y - (0.325 - dr));
		c = mix(c, foam, fo);
		e = mix(e, foam * 0.08, fo);
		e += vec3(1.0, 0.9, 0.7) * smoothstep(0.05, 0.02, abs(n.x + 0.62)) * step(0.1, t) * 0.10;
	}
	ALBEDO = shown(c * 0.72);
	ROUGHNESS = 0.45;
	SPECULAR = 0.4;
	EMISSION = shown(e * (1.0 + 0.5 * drive));
}
