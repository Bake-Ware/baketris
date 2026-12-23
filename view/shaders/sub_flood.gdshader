shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "sub.gdshaderinc"
uniform float high = 0.0;         // where it stands
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy; }
void fragment() {
	float s = high + (0.16 * sin(wp.x * 0.9 + clock * 1.7) + 0.10 * sin(wp.x * 2.3 - clock * 2.6)) * (1.0 + 2.5 * smoothstep(3.0, 0.0, boom_) + drive_);
	float d = s - wp.y;
	if (d < 0.0) discard;
	float n1 = vnoise(wp * vec2(0.9, 1.4) + vec2(clock * 0.5, 0.0)), n2 = vnoise(wp * vec2(1.3, 1.9) - vec2(clock * 0.4, 2.0));
	float ca = pow(max(1.0 - abs(n1 + n2 - 1.0) * 3.5, 0.0), 3.0);
	vec3 c = mix(vec3(0.02, 0.20, 0.24), vec3(0.004, 0.05, 0.08), smoothstep(0.0, 5.0, d));
	c += mix(vec3(0.15, 0.75, 0.75), vec3(0.9, 0.12, 0.05), sb_alarm() * 0.6) * ca * 0.30 * exp(-d * 0.3);
	float top = smoothstep(0.14, 0.03, d);
	vec2 g = vec2(wp.x * 2.2, (wp.y + clock * 0.9) * 2.2), id = floor(g);
	float h = hash21(id + 77.0);
	c += vec3(0.4, 0.8, 0.85) * smoothstep(0.08, 0.0, abs(length(fract(g) - 0.5) - 0.12 - 0.18 * h)) * step(0.72, h) * 0.30;
	c = mix(c, vec3(0.70, 0.95, 0.98), top * 0.8);
	ALBEDO = shown(c);
	ALPHA = mix(0.72, 0.95, top);
}
