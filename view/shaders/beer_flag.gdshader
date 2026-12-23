shader_type spatial;
render_mode cull_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// Bunting. INSTANCE_CUSTOM: rgb its colour, a a seed
uniform float wind = 0.0;
varying flat vec4 who;
varying vec2 p;
void vertex() {
	who = INSTANCE_CUSTOM;
	p = VERTEX.xy;
	float d = -VERTEX.y;
	float a = sin(clock * 1.7 + who.a * 6.28 + MODEL_MATRIX[3].x * 0.3) * (0.12 + 0.12 * heat * 0.3) + wind * sin(clock * 17.0 + who.a * 9.0);
	VERTEX.z += d * a;
	VERTEX.x += d * a * 0.25 + 0.05 * sin(d * 5.0 - clock * 2.0 + who.a * 9.0) * d;
}
void fragment() {
	vec3 c = lin(who.rgb);
	float e = (0.52 + p.y * 0.42) - abs(p.x);
	c = mix(vec3(0.85, 0.78, 0.62), c, smoothstep(0.04, 0.06, e));
	c *= 0.62 + 0.2 * vnoise(p * 9.0);
	ALBEDO = shown(c);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	EMISSION = shown(c * 0.05);
}
