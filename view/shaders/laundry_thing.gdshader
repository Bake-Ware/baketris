shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "laundry.gdshaderinc"
uniform int what = 0;             // 0 plain, 1 a basket, 2 knitted, 3 an eye, 4 the line
uniform vec3 col : source_color = vec3(1.0);
uniform vec3 col2 : source_color = vec3(1.0);
uniform vec2 look = vec2(0.0);
uniform float shut = 0.0;
varying vec3 op;
varying vec3 wn;
varying float part;
void vertex() { op = VERTEX; part = UV2.x; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 n = normalize(wn), a = lin(col), b = lin(col2), c = a;
	float li = 0.26 + 0.78 * clamp(dot(n, vec3(-0.35, 0.72, 0.60)), 0.0, 1.0);
	if (what == 1) {
		vec2 g = vec2(atan(op.x, op.z) * 7.0, op.y * 3.2);
		float ov = mod(floor(g.x) + floor(g.y), 2.0);
		vec2 f = fract(g) - 0.5;
		c = mix(vec3(0.34, 0.14, 0.04), vec3(0.80, 0.42, 0.14), ov) * (1.0 - 2.4 * (ov > 0.5 ? f.y * f.y : f.x * f.x));
		if (part > 0.25) c = vec3(0.74, 0.36, 0.12) * (0.75 + 0.3 * sin(atan(op.x, op.z) * 40.0 + op.y * 20.0));
	} else if (what == 2) {
		float st = fract(op.y * 1.1);
		c = part < 0.25 ? mix(a, b, smoothstep(0.03, -0.03, abs(st - 0.5) - 0.22)) : part < 0.6 ? a : part < 0.8 ? b : vec3(0.30, 0.01, 0.04);
		vec2 g = vec2(atan(op.x, op.z) * 9.0, op.y * 9.0);
		c *= 0.70 + 0.40 * sin(3.1416 * fract(g.y - abs(fract(g.x) - 0.5) * 1.1));
		c += c * pow(1.0 - clamp(n.z, 0.0, 1.0), 2.0) * 0.3;
	} else if (what == 3) {
		vec2 p = op.xy - look * 0.42;
		c = mix(vec3(0.95), vec3(0.005), smoothstep(0.03, -0.03, length(p) - 0.42));
		if (shut > 0.5) c = a * (0.6 + 0.4 * smoothstep(0.05, 0.1, abs(op.y + 0.1)));
		c += smoothstep(0.03, -0.03, length(op.xy - vec2(-0.3, 0.38)) - 0.13);
		li = 0.72 + 0.28 * n.y;
	} else if (what == 4) c = vec3(0.80, 0.72, 0.58) * (0.75 + 0.25 * sin(op.x * 40.0 + op.y * 40.0));
	ALBEDO = shown(c * li + lc_hue(clock * 0.2) * drive_ * 0.06);
}
