shader_type spatial;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// a bottle with coloured sands laid in it, the way they sell them: layers, and little dunes in the layers
uniform vec3 sands[8];
uniform float seed = 0.0;
varying vec3 p;
varying float a;
void vertex() { p = VERTEX; a = atan(VERTEX.x, VERTEX.z); }
void fragment() {
	float y = p.y * 4.6 + seed * 3.0 + 0.55 * abs(fract(a * 1.6 + seed) - 0.5) * step(0.4, fract(floor(p.y * 2.3 + seed) * 0.37)) + 0.12 * vnoise(vec2(a * 3.0, p.y * 3.0));
	float id = floor(y);
	vec3 c = sands[int(mod(id * 3.0 + floor(seed * 2.0), 8.0))];
	c *= 0.86 + 0.28 * ihash(floor(vec2(a, p.y) * 46.0));
	ALBEDO = mix(c, c * 0.6, smoothstep(0.12, 0.0, fract(y)));
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	EMISSION = ALBEDO * 0.10;
	ALBEDO = shown(ALBEDO);
	EMISSION = shown(EMISSION);
}
