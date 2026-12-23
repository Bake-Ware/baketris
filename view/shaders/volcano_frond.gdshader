shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// a palm's leaf: UV.x along it, UV.y across a leaflet; the wind goes through it, a blast bends it over
uniform float blow = 0.0;
uniform float erupt = 0.0;
varying float sh;
varying vec2 uv_;
varying flat float sd;
void vertex() {
	sd = INSTANCE_CUSTOM.r;
	uv_ = UV;
	float u = UV.x, T = clock * 1.3 + heat_t * 0.3;
	float w = sin(T + sd * 20.0 + u * 2.0) * 0.16 + sin(T * 2.3 + sd * 40.0 + u * 5.0) * 0.07;
	VERTEX.y += (w - blow * 0.9 * sin(clock * 9.0 + sd * 9.0)) * u * u * 1.4;
	VERTEX.z += (w * 0.7 + 0.8 * blow) * u * u;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sh = abs(dot(n, normalize(vec3(-0.55, 0.35, -0.5))));
}
void fragment() {
	vec3 c = mix(vec3(0.004, 0.026, 0.014), vec3(0.125, 0.200, 0.022), clamp(sh * 0.95 + 0.15 * uv_.y, 0.0, 1.0));
	c = mix(c, vec3(0.75, 0.28, 0.05), 0.22 * sh * uv_.x);
	c *= 0.80 + 0.35 * fract(sd * 7.0);
	c = mix(c, vec3(0.42, 0.24, 0.09), step(uv_.y, 0.0) * 0.8);
	c *= 1.0 - 0.35 * mood.y;
	c += vec3(1.0, 0.24, 0.04) * erupt * 0.12;
	ALBEDO = shown(c);
}
