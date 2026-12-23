shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "laundry.gdshaderinc"
uniform float up = 0.0;           // how far they have risen
varying flat vec4 inst;
varying vec2 p;
varying float gone;
void vertex() {
	inst = INSTANCE_CUSTOM;
	p = VERTEX.xy * 2.0;
	float k = fract(inst.r + up * (0.6 + 0.8 * inst.g)), side = inst.b < 0.5 ? -1.0 : 1.0;
	float z = mix(-3.0, 4.0, fract(inst.b * 2.0));
	float x = 6.6 + (0.4663 * (24.4 - z) * 1.62 - 6.0) * inst.a;
	vec3 at = vec3(side * x + 0.6 * sin(k * 17.0 + inst.g * 9.0), -4.0 + 30.0 * k, z);
	float r = mix(0.35, 1.25, inst.g * inst.g);
	gone = smoothstep(0.90 + 0.09 * inst.a, 0.93 + 0.09 * inst.a, k);              // it bursts
	r *= smoothstep(0.0, 0.08, k) * (1.0 + 0.5 * gone);
	float wob = sin(k * 90.0 + inst.r * 20.0) * 0.06;
	VERTEX = at + vec3(VERTEX.xy * vec2(1.0 + wob, 1.0 - wob) * r * 2.0, 0.0);
}
void fragment() {
	float r = length(p);
	if (r > 1.0) discard;
	float f = pow(r, 3.5), sw = vnoise(p * 1.3 + inst.rg * 9.0 + vec2(0.0, clock * 0.25));
	vec3 film = 0.50 + 0.50 * cos(6.28318 * (r * r * 1.1 + sw * 1.2 + inst.g + vec3(0.0, 0.33, 0.67)));
	float hl = smoothstep(0.13, 0.05, length((p - vec2(-0.42, 0.48)) * vec2(1.0, 1.5))) + 0.6 * smoothstep(0.10, 0.03, length(p - vec2(0.45, -0.52)));
	vec3 c = film * vec3(1.05, 1.0, 1.1) + hl;
	float a = (0.07 + 0.62 * f * smoothstep(1.0, 0.95, r) + hl) * (1.0 - gone) + gone * smoothstep(0.10, 0.0, abs(r - 0.9)) * step(0.4, fract(atan(p.y, p.x) * 3.0)) * 0.7;
	ALBEDO = shown(c);
	ALPHA = clamp(a, 0.0, 1.0);
}
