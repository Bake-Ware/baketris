shader_type spatial;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
uniform int floor_ = 0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (floor_ == 1) {                                                   // the wooden counter
		vec2 p = wp.xz * vec2(1.0, 0.45);
		float pl = floor(p.y);
		float g = fbm(vec2(p.x * 0.5 + pl * 9.0, p.y * 7.0));
		ALBEDO = mix(vec3(0.36, 0.20, 0.09), vec3(0.62, 0.40, 0.20), g) * (1.0 - 0.5 * smoothstep(0.03, 0.0, fract(p.y)));
		ROUGHNESS = 0.5;
		float fl = smoothstep(0.62, 0.8, fbm(wp.xz * 0.7));
		ALBEDO = mix(ALBEDO, vec3(0.92, 0.88, 0.82), fl * 0.7);          // flour
	} else {
		vec2 p = wp.xy * 0.55;
		vec2 f = abs(fract(p) - 0.5);
		float grout = smoothstep(0.46, 0.485, max(f.x, f.y));
		float chk = mod(floor(p.x) + floor(p.y), 2.0);
		vec3 c = mix(vec3(0.74, 0.66, 0.52), vec3(0.46, 0.60, 0.57), chk);
		c *= 0.9 + 0.1 * hash21(floor(p));
		ALBEDO = mix(c, vec3(0.42, 0.36, 0.30), grout) * 0.72;
		ROUGHNESS = mix(0.22, 0.9, grout);
		EMISSION = vec3(1.0, 0.45, 0.12) * heat * 0.018 * (0.6 + beat);
	}
	ALBEDO = shown(ALBEDO);
	EMISSION = shown(EMISSION);
}
