shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "laundry.gdshaderinc"
varying flat vec4 inst;
varying vec3 op;
varying vec3 on;
varying vec3 wn;
varying float part;
// boxes of powder and bottles of softener, with a picture each: a sun, bubbles, waves, a diamond
void vertex() {
	inst = INSTANCE_CUSTOM;
	op = VERTEX; on = NORMAL; part = UV2.x;
	float t = max(boom_ - 0.1 - 0.1 * inst.g, 0.0);
	VERTEX.x += (VERTEX.y + 0.5) * sin(t * 13.0 + inst.r * 6.0) * exp(-t * 2.5) * 0.3 * step(0.001, t);
	VERTEX.y += abs(sin(t * 9.0)) * exp(-t * 2.2) * 0.5 + (gust.x * 0.05 + drive_ * 0.04) * abs(sin(clock * 30.0 + inst.r * 9.0));
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 a = lc_dye(inst.r + 0.02), b = lc_dye(inst.g * 0.9 + 0.13), c;
	if (distance(a, b) < 0.4) b = a.g > 0.7 ? vec3(0.05, 0.26, 0.80) : vec3(0.95, 0.90, 0.78);
	c = a;
	if (abs(on.z) > 0.5 || part > 0.25) {
		vec2 p = op.xy * 2.0;
		float w = floor(inst.b * 4.0), r = length(p - vec2(0.0, 0.12)), f = fwidth(p.x) + 0.01;
		if (w < 1.0) c = mix(c, b, smoothstep(f, -f, r - 0.45 - 0.14 * step(0.5, fract(atan(p.y - 0.12, p.x) * 1.9099)) * step(0.40, r)));
		else if (w < 2.0) c = mix(c, b, max(smoothstep(f, -f, abs(length(p - vec2(-0.15, 0.2)) - 0.34) - 0.08), max(smoothstep(f, -f, length(p - vec2(0.42, -0.12)) - 0.17), smoothstep(f, -f, length(p - vec2(0.30, 0.50)) - 0.10))));
		else if (w < 3.0) c = mix(c, b, clamp(smoothstep(f, -f, abs(p.y - 0.15 * sin(p.x * 6.0)) - 0.12) + smoothstep(f, -f, abs(p.y - 0.42 - 0.15 * sin(p.x * 6.0)) - 0.07), 0.0, 1.0));
		else c = mix(c, b, smoothstep(f, -f, abs(p.x) + abs(p.y - 0.1) - 0.55));
		c = mix(c, vec3(0.94, 0.90, 0.80), smoothstep(f, -f, abs(p.y + 0.66) - 0.10));
	}
	if (part > 0.6) c = b;
	vec3 n = normalize(wn);
	c *= 0.26 + 0.62 * clamp(dot(n, vec3(-0.35, 0.72, 0.60)), 0.0, 1.0);
	c *= 0.75 + 0.35 * smoothstep(-0.5, 0.5, op.y);
	ALBEDO = shown(c + lc_hue(clock * 0.2) * drive_ * 0.08);
}
