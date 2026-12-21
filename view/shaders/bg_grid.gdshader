shader_type spatial;
render_mode unshaded;
#include "common.gdshaderinc"
uniform vec3 c1 : source_color = vec3(1.0, 0.15, 0.6);
uniform vec3 c2 : source_color = vec3(0.1, 0.6, 1.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * 0.5 + vec2(0.0, (clock * 0.5 + heat_t * 0.9));
	vec2 g = abs(fract(p) - 0.5);
	vec2 fw = fwidth(p);
	float lx = smoothstep(0.5 - fw.x * 1.5 - 0.02, 0.5, g.x), lz = smoothstep(0.5 - fw.y * 1.5 - 0.02, 0.5, g.y);
	float fade = exp(-abs(wp.z + 2.0) * 0.045);
	float wave = 0.5 + 0.5 * sin(wp.z * 0.5 + clock * 3.0);
	vec3 c = mix(c1, c2, smoothstep(-14.0, 14.0, wp.x + 5.0 * sin(clock * 0.2)));
	vec3 col = c * (lx + lz) * fade * (0.40 + 0.35 * heat * wave + 0.5 * beat);
	// the tubes mirrored in the wet floor, roughly
	col += c * 0.05 * fade * (0.6 + 0.4 * fbm(wp.xz * vec2(2.0, 0.4)));
	ALBEDO = col;
}
