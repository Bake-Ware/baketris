shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// hills flown over, in steps
varying float h;
varying float far;
void vertex() {
	vec2 w = VERTEX.xz + vec2(0.0, -(clock * 3.0 + heat_t * 4.0));
	float m = smoothstep(5.0, 18.0, abs(VERTEX.x));
	h = (inoise(w * 0.14) + 0.5 * inoise(w * 0.33)) * m;
	VERTEX.y += h * (7.0 + heat * beat);
	far = VERTEX.z;
}
void fragment() {
	float sl = clamp(0.5 + dFdx(h) * 14.0, 0.05, 1.0);
	vec3 c = mix(vec3(0.02, 0.25, 0.12), vec3(0.15, 0.9, 0.35), h * 0.8) * sl;
	c = mix(c, vec3(0.9, 0.7, 0.2) * sl, smoothstep(0.85, 1.05, h));
	ALBEDO = c * smoothstep(-58.0, -10.0, far);
	ALBEDO = shown(ALBEDO);
}
