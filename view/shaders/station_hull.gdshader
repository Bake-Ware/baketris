shader_type spatial;
render_mode cull_back, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// the station's own inside: padded panels, seams, screws, labels without words; UV2.x says of what: 0 white panel, 0.05 dark, 0.1 orange, 0.15 a lamp,
// 0.2 a screen, 0.25 blue, 0.3 a row of lamps, 0.35 rubber, 0.4 bare metal, 0.45 an alarm
uniform float power = 1.0;
uniform float alarm = 0.0;
uniform float run = 0.0;
varying flat int k;
varying vec3 op;
varying vec3 on;
void vertex() {
	k = int(UV2.x * 20.0 + 0.5);
	op = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	on = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 a = abs(on);
	vec2 p = a.z > a.x && a.z > a.y ? op.xy : a.x > a.y ? op.zy + 3.0 : op.xz + 7.0;
	vec3 c = vec3(0.30, 0.32, 0.35), e = vec3(0.0);
	float rough = 0.55;
	if (k == 0) {
		vec2 g = p / vec2(2.3, 1.7), i = floor(g), f = (abs(fract(g) - 0.5) - 0.5) * vec2(2.3, 1.7);
		float d = -max(f.x, f.y);
		c = mix(vec3(0.27, 0.29, 0.33), vec3(0.42, 0.44, 0.48), ihash(i) * 0.7) * (0.86 + 0.2 * vnoise(p * 2.0));
		c *= mix(0.22, 1.0, smoothstep(0.02, 0.05, d));
		c += 0.10 * smoothstep(0.03, 0.0, abs(d - 0.075));
		vec2 s = abs(f) - 0.17;
		if (length(s) < 0.055) c = vec3(0.09, 0.10, 0.12) + 0.2 * step(abs(s.x + s.y), 0.012);
		float h = ihash(i + 5.0);
		vec2 u = fract(g) - 0.5;
		if (h > 0.72) { if (abs(u.x) < 0.30 && abs(u.y) < 0.26) c = vec3(0.045, 0.055, 0.07) * (1.0 + 1.2 * step(0.5, fract(p.y * 7.0))); }
		else if (h > 0.52) { if (abs(u.y + 0.22) < 0.05 && abs(u.x) < 0.36) c = mix(vec3(0.75, 0.24, 0.03), vec3(0.03), step(0.5, fract((p.x + p.y) * 3.0))); }
		else if (h > 0.36) { if (abs(u.y - 0.1) < 0.12 && abs(u.x + 0.2) < 0.12) { float on_ = step(0.4, ihash(floor(p * 7.0) + floor(clock * 1.5))); c = vec3(0.02); e = mix(vec3(0.1, 0.7, 1.0), vec3(1.0, 0.5, 0.1), step(0.75, ihash(floor(p * 7.0)))) * on_ * step(length(fract(p * 7.0) - 0.5), 0.3) * 0.7; } }
	} else if (k == 1) c = vec3(0.050, 0.056, 0.070) * (0.8 + 0.4 * vnoise(p * 3.0));
	else if (k == 2) { c = vec3(0.62, 0.20, 0.03); rough = 0.4; }
	else if (k == 3) { c = vec3(0.4); e = mix(vec3(0.62, 0.82, 1.0) * 0.95, vec3(1.0, 0.10, 0.05) * (0.35 + 0.9 * (0.5 + 0.5 * sin(clock * 7.0))), clamp(alarm + mood.x * 0.7, 0.0, 1.0)); }
	else if (k == 4) {                                                // a screen: an orbit going round, bars, lines being written
		vec2 u = p * 1.3;
		c = vec3(0.004, 0.012, 0.022);
		float w = abs(fract(u.y * 0.5 + 0.3) - 0.5 - 0.20 * sin(u.x * 1.6 + clock * 0.8) * step(0.0, sin(floor(u.y * 0.5 + 0.3) + 1.0)));
		e = vec3(0.10, 0.75, 1.0) * smoothstep(0.035, 0.010, w) * 0.8;
		float bar = step(0.62, fract(u.y * 3.0)) * step(fract(u.x * 0.25), ihash(vec2(floor(u.y * 3.0), floor(clock * 0.7 + ihash(vec2(floor(u.y * 3.0), 1.0))))));
		e += vec3(0.05, 0.40, 0.55) * bar * 0.40;
		e += vec3(0.02, 0.10, 0.14) * step(0.92, max(fract(u.x), fract(u.y)));
		e = mix(e, e.brg * vec3(1.6, 0.5, 0.3), clamp(alarm + mood.x, 0.0, 1.0));
	} else if (k == 5) {                                              // the sun's wings: cells, and gold between them
		vec2 u = abs(fract(vec2(UV.x * 2.2, op.y * 0.9)) - 0.5);
		c = mix(vec3(0.012, 0.030, 0.105), vec3(0.030, 0.085, 0.24), vnoise(floor(vec2(UV.x * 2.2, op.y * 0.9)) * 3.0));
		c = mix(c, vec3(0.42, 0.25, 0.07), step(0.445, max(u.x, u.y)));
		rough = 0.25;
	} else if (k == 6) {                                                // lamps along the edge that run after one another
		float t = p.y * 0.9, on_ = pow(0.5 + 0.5 * sin(floor(t) * 0.9 - run), 6.0);
		c = vec3(0.05);
		e = mix(vec3(0.15, 0.65, 1.0), vec3(1.0, 0.16, 0.05), clamp(alarm + mood.x, 0.0, 1.0)) * step(abs(fract(t) - 0.5), 0.33) * (0.16 + 0.95 * on_);
	} else if (k == 7) { c = vec3(0.022, 0.024, 0.030); rough = 0.8; }
	else if (k == 8) { c = vec3(0.34, 0.35, 0.38); rough = 0.3; }
	else { c = vec3(0.35, 0.05, 0.02); e = vec3(1.0, 0.09, 0.03) * (0.10 + 1.5 * alarm); }
	// daylight from outside, blue from below
	float lit = 0.5 + 0.5 * on.z;
	ALBEDO = shown(c);
	EMISSION = shown(e * power + c * (vec3(0.05, 0.10, 0.17) * (0.6 - 0.6 * on.y) + 0.05 * lit));
	ROUGHNESS = rough;
	SPECULAR = 0.5;
}
