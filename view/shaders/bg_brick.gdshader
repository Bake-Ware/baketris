shader_type spatial;
render_mode diffuse_lambert;
#include "common.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xy * vec2(0.55, 1.15);
	float row = floor(p.y);
	p.x += mod(row, 2.0) * 0.5;
	vec2 id = vec2(floor(p.x), row);
	vec2 f = fract(p);
	float j = fbm(wp.xy * 2.2);
	float mortar = min(min(f.x, 1.0 - f.x) * 1.9, min(f.y, 1.0 - f.y)) + (j - 0.5) * 0.06;
	float br = smoothstep(0.03, 0.075, mortar);
	vec3 brick = mix(vec3(0.20, 0.085, 0.06), vec3(0.30, 0.15, 0.10), hash21(id)) * (0.6 + 0.8 * j);
	vec3 col = mix(vec3(0.17, 0.16, 0.15) * (0.6 + 0.6 * j), brick, br);
	col *= mix(0.35, 1.0, smoothstep(-2.0, 7.0, wp.y + 4.0 * fbm(wp.xy * 0.35)));          // soot from the floor up
	col = mix(col, vec3(0.04), smoothstep(0.55, 0.8, fbm(wp.xy * 0.28 + 4.0)) * 0.75);
	// a painted stripe, worn through
	float stripe = step(abs(wp.y - 6.0), 0.8) * smoothstep(0.35, 0.5, fbm(wp.xy * 1.3 + 2.0));
	float haz = step(0.5, fract((wp.x + wp.y) * 0.35));
	col = mix(col, mix(vec3(0.05), vec3(0.62, 0.42, 0.03), haz), stripe * 0.8);
	col *= 0.55 * mix(1.0, 0.55, smoothstep(13.0, 6.0, abs(wp.x)));     // darker behind the well and the HUD
	ALBEDO = col;
	ROUGHNESS = 0.9;
	NORMAL_MAP = vec3(0.5 + (j - 0.5) * 0.5, 0.5 + (br - 0.6) * 0.3, 1.0);
	EMISSION = vec3(1.0, 0.25, 0.05) * heat * 0.030 * (0.5 + beat) * (0.4 + 0.9 * fbm(wp.xy * 0.3 + vec2(0.0, -clock * 0.4)));
}
