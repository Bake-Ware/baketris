shader_type spatial;
render_mode cull_back, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// The jam in the streets: small cars, buses, vans that creep along their lanes, and go when it is all out. INSTANCE_CUSTOM: x its colour, y how far along,
// z a seed, w how long. The instance's own x is the way it goes. go: how far the whole of it has moved.
uniform float night = 0.0;
uniform float go = 0.0;
uniform float brake = 0.0;
uniform float lane = 90.0;
varying flat vec4 cu;
varying vec3 op;
varying vec3 on;
void vertex() {
	cu = INSTANCE_CUSTOM;
	op = VERTEX; on = NORMAL;
	float x = go + 0.32 * sin(clock * 0.45 + cu.y * 11.0);                    // (one goes a bit, the next one after it)
	x = mod(cu.y * lane + x + lane * 0.5, lane) - lane * 0.5;
	VERTEX.x = VERTEX.x * (1.0 + cu.w * 1.6) + x;
	if (VERTEX.z > 0.5 && cu.w < 0.3) { VERTEX.x += 0.1; }
}
vec3 paint(float h) {
	h = fract(h) * 8.0;
	return h < 1.0 ? vec3(0.72, 0.05, 0.05) : h < 2.0 ? vec3(0.05, 0.20, 0.60) : h < 3.0 ? vec3(0.85, 0.52, 0.03) : h < 4.0 ? vec3(0.72, 0.72, 0.70) : h < 5.0 ? vec3(0.06, 0.40, 0.30)
		: h < 6.0 ? vec3(0.42, 0.10, 0.50) : h < 7.0 ? vec3(0.80, 0.24, 0.03) : vec3(0.22, 0.45, 0.06);
}
void fragment() {
	vec3 col = paint(cu.x), c = col, e = vec3(0.0);
	float L = 0.95;
	if (on.z > 0.5) {
		vec2 p = op.xy;
		float gx = abs(p.x + 0.05) - 0.46;
		if (gx < 0.0 && abs(p.y) < 0.36 && (abs(p.x + 0.08) > 0.24 || abs(p.y) > 0.29)) c = vec3(0.035, 0.07, 0.11);
		if (cu.w > 0.3) { c = col; if (p.x > 0.62 && p.x < 0.82) c = vec3(0.035, 0.07, 0.11); if (abs(fract(p.x * 2.0) - 0.5) < 0.16 && abs(p.y) < 0.17) c = mix(col, vec3(1.0), 0.35); }
	} else c = col * 0.55;
	float y = abs(abs(op.y) - 0.28);
	if (op.x > 0.84 && y < 0.12) { c = vec3(0.9, 0.85, 0.7); e = vec3(1.0, 0.86, 0.55) * (0.15 + 1.1 * night); }
	if (op.x < -0.86 && y < 0.12) { c = vec3(0.5, 0.02, 0.02); e = vec3(1.0, 0.04, 0.02) * (0.25 + 0.6 * night + 0.6 * brake); }
	if (fract(cu.z * 7.0) > 0.7 && abs(op.y) > 0.36 && abs(op.x) > 0.70 && op.y * (fract(cu.z * 3.0) - 0.5) > 0.0) e = vec3(1.0, 0.40, 0.02) * step(0.5, fract(clock * 1.4 + cu.z * 5.0));
	c *= mix(vec3(1.0), vec3(0.18, 0.20, 0.42), night);
	ALBEDO = shown(c);
	EMISSION = shown(e + c * 0.10);
	ROUGHNESS = 0.35;
}
