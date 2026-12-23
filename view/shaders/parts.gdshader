shader_type spatial;
render_mode cull_back, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// Things put together of many parts in one mesh (BlockMesh.merge): UV2.x which part, UV2.y how rough it is. tints: its colour as written
// (sRGB), and how much of its own light it gives
uniform vec4 tints[16];
uniform float power = 1.0;            // of all their light
uniform float grain = 0.12;
uniform float dim = 0.0;              // the lights in the room are out: 0..1
varying flat vec4 tint;
varying flat float rough;
varying vec3 op;
void vertex() {
	int k = clamp(int(UV2.x * 20.0 + 0.5), 0, 15);
	tint = tints[k];
	tint.rgb = pow(tint.rgb, vec3(2.2));
	rough = UV2.y;
	op = VERTEX;
}
void fragment() {
	vec3 c = tint.rgb * (1.0 - grain + 2.0 * grain * vnoise(op.xy * 4.0 + op.zz * 3.0));
	c *= mix(vec3(1.0), vec3(0.13, 0.15, 0.30), dim * step(tint.a, 1.0));
	ALBEDO = shown(c);
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	vec3 lamp_ = vec3(1.25, 0.44, 0.055) * (0.55 + 0.45 * min(power, 1.4));                 // (a window at night: deep orange, not white)
	EMISSION = shown(tint.a > 1.0 && dim > 0.0 ? mix(tint.rgb * tint.a * power, lamp_, dim) : tint.rgb * (0.05 * (1.0 - 0.6 * dim) + tint.a * power));
}
