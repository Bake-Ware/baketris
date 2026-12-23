shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// The skeleton that is being put together, a quad to a bone. custom: its number (of 64), what it is (0 a long bone, 1 a rib, 2 the skull, 3 a joint of the back, 4 the jaw,
// 5 the hip, 6 a claw), a seed. have: how many are there; those missing are drawn in chalk. alive: 0..1 it dances
uniform float have = 0.0;
uniform float alive = 0.0;
uniform float roar = 0.0;
uniform vec3 foot = vec3(0.0);
varying flat vec4 cu;
varying flat float fresh;
varying flat float there;
varying vec2 q;
varying flat vec2 size_;
void vertex() {
	cu = INSTANCE_CUSTOM;
	float no = floor(cu.x * 64.0);
	there = step(no + 0.5, have + 0.5) * step(0.5, have);
	fresh = clamp(have - no, 0.0, 1.0); if (no < have - 1.0) fresh = 1.0;
	size_ = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	q = (VERTEX.xy) * size_;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, m = MODEL_MATRIX[3].xyz;
	vec2 h = m.xy - foot.xy;                                                             // how high in it
	float t = clock * 5.2 + heat_t * 0.5, up = clamp(h.y / 12.0, 0.0, 1.3);
	vec2 d = vec2(0.55 * sin(t) * up * up + 0.10 * sin(t * 2.0 + h.y), 0.28 * abs(sin(t)) * smoothstep(0.1, 0.5, up)) * alive;
	d.x += (0.05 * sin(clock * 0.8 + h.y * 0.3)) * up;
	if (cu.y > 0.60 && cu.y < 0.75) { float a = -(0.42 * roar + 0.10 * alive * (0.5 + 0.5 * sin(t * 2.0))); vec2 pv = m.xy + vec2(1.9, 0.5); vec2 r = w.xy - pv; w.xy = pv + vec2(r.x * cos(a) - r.y * sin(a), r.x * sin(a) + r.y * cos(a)); }     // the jaw falls
	if (cu.y > 0.24 && cu.y < 0.45) d.y += 0.22 * roar;
	w.xy += d;
	if (there > 0.5) {                                                                       // it comes flying from the well
		float k = 1.0 - fresh; vec2 r = w.xy - m.xy; float a = k * 7.0; w.xy = m.xy + vec2(r.x * cos(a) - r.y * sin(a), r.x * sin(a) + r.y * cos(a)) * (1.0 + 0.6 * sin(fresh * 3.14159)); w.xy += k * k * vec2(-15.0, -4.0) + vec2(0.0, 6.0 * k * fresh);
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
float sg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
void fragment() {
	vec2 p = q, s = size_ * 0.5; float px = fwidth(p.x) * 1.2, d = 9.0, hole = 9.0; int k = int(cu.y * 7.0);
	if (k == 0) { float L = s.x - s.y * 0.95; d = sg(p, vec2(-L, 0.0), vec2(L, 0.0)) - s.y * (0.40 + 0.10 * pow(p.x / L, 2.0)); d = min(d, length(vec2(abs(p.x) - L, abs(p.y) - s.y * 0.40)) - s.y * 0.52); }
	else if (k == 1) { vec2 c = p + vec2(-s.x * 0.55, -s.y * 0.55); d = max(abs(length(c * vec2(1.0, 0.86)) - s.x * 1.18) - 0.115 * (1.3 - 0.8 * smoothstep(0.0, -s.y * 1.5, c.y)), c.x - 0.25 * s.x); d = max(d, c.y - s.y * 0.35); }
	else if (k == 2) {                                                                       // the skull, looking to the left
		vec2 u = p / s; float up = 0.62 * sqrt(max(1.0 - pow(max(u.x - 0.25, 0.0) / 0.72, 2.0), 0.0)) - 0.30 * smoothstep(0.1, -0.95, u.x), lo = -0.52 - 0.10 * u.x; d = max(max(u.y - up, lo - u.y), -u.x - 0.96) * s.y; d = max(d, (abs(u.x) - 0.96) * s.x);
		hole = (length((u - vec2(0.36, 0.14)) * vec2(1.25, 1.0)) - 0.21) * s.y; hole = min(hole, (length((u - vec2(-0.08, -0.02)) * vec2(1.0, 1.25)) - 0.22) * s.y); hole = min(hole, (length((u - vec2(-0.74, 0.06)) * vec2(1.4, 1.5)) - 0.12) * s.y);
		float te = max(abs(fract(u.x * 5.5) - 0.5) / 5.5 * s.x - 0.17 * (u.y + 0.98) / 0.42 * s.y * 0.6, max(-0.98 - u.y, u.y + 0.45) * s.y); d = min(d, max(te, max(u.x - 0.25, -u.x - 0.92) * s.x));
	} else if (k == 4) { vec2 u = p / s; float to = -0.05 + 0.75 * smoothstep(0.35, 0.95, u.x); d = max(max(u.y - to, -0.62 + 0.25 * u.x * u.x - u.y) * s.y, (abs(u.x) - 0.95) * s.x); float te = max(abs(fract(u.x * 5.5 + 0.5) - 0.5) / 5.5 * s.x - 0.16 * (0.65 - u.y) * s.y * 0.8, max(u.y - 0.65, -0.1 - u.y) * s.y); d = min(d, max(te, max(u.x - 0.25, -u.x - 0.90) * s.x)); }
	else if (k == 3) { d = length(p * vec2(1.0, 1.0)) - s.y * 0.42; d = min(d, sg(p, vec2(0.0), vec2(0.10, s.y * 0.92)) - s.y * 0.20); d = min(d, length(p - vec2(s.x * 0.5, 0.0)) - s.y * 0.26); }
	else if (k == 5) { d = length(p * vec2(0.62, 1.0)) - s.y * 0.80; hole = length(p - vec2(-0.1, -0.05)) - s.y * 0.22; d = min(d, sg(p, vec2(0.0), vec2(-s.x * 0.7, -s.y * 0.9)) - s.y * 0.20); }
	else { d = 9.0; for (int i = 0; i < 3; i++) { float f = float(i); d = min(d, sg(p, vec2(s.x * 0.7, s.y * 0.2), vec2(-s.x * (0.75 - 0.32 * f), -s.y * 0.75)) - 0.13 * (1.0 - 0.0)); } }
	d = max(d, -hole);
	vec3 c = vec3(0.95, 0.87, 0.69) * (0.50 + 0.52 * smoothstep(0.0, -0.28, d)) * (0.80 + 0.25 * smoothstep(-s.y, s.y, p.y)) * (0.90 + 0.16 * vnoise(p * 6.0 + cu.z * 30.0));
	c += vec3(1.0, 0.75, 0.30) * (1.0 - smoothstep(0.6, 1.0, fresh)) * 0.6;
	float a = smoothstep(px, -px, d);
	if (hole < 0.12 && k == 2) { float ey = length((p / s - vec2(0.36, 0.14)) * vec2(1.25, 1.0)); c = mix(c, vec3(0.10, 0.05, 0.03), smoothstep(0.12, 0.0, hole)); if (hole < 0.0) { c = vec3(0.07, 0.035, 0.025); a = max(a, smoothstep(px, -px, hole)); c = mix(c, vec3(1.0, 0.45, 0.08) * 1.2, smoothstep(0.13, 0.06, ey) * max(alive, roar)); } }
	c = mix(c, c * vec3(0.30, 0.42, 0.55) + vec3(0.25, 0.95, 0.85) * smoothstep(0.02, -0.10, d) * (0.35 + 0.2 * beat), alive * 0.75);
	c = pow(max(c, vec3(0.0)), vec3(1.30)) * 1.25;
	if (there < 0.5) { a = smoothstep(0.045 + px, 0.02, abs(d + 0.03)) * 0.55; c = vec3(1.0, 0.97, 0.88); }
	ALBEDO = shown(c); ALPHA = a;
}
