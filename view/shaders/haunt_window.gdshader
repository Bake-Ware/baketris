shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "haunt.gdshaderinc"
varying vec2 p;                   // -1..1 across, -1.45..1.45 up
varying vec3 wp;
void vertex() { p = VERTEX.xy * vec2(2.0, 2.9); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {                 // a tall window in a pointed arch: the moon, clouds that hurry, a tree that would like to come in
	vec2 a = vec2(abs(p.x), p.y - 0.35);
	float arch = a.y < 0.0 ? a.x - 1.0 : length(vec2(a.x + 0.35, a.y)) - 1.35;
	arch = max(arch, -1.45 - p.y);
	if (arch > 0.0) discard;
	vec3 n = normalize(vec3(p.x * 0.6, 0.0, 1.0));
	vec3 st = vec3(0.17, 0.17, 0.15) * (0.7 + 0.5 * vnoise(p * 7.0)) * hm_light(wp, n) * 2.2;
	float ba = min(min(abs(a.x), abs(a.x - 0.5)), abs(fract(p.y * 1.4 + 0.2) - 0.5) / 1.4);
	if (arch > -0.13 || ba < 0.028) { ALBEDO = shown(st * (arch > -0.13 ? 1.0 : 0.35)); }
	else {
		vec3 c = mix(vec3(0.010, 0.030, 0.060), vec3(0.020, 0.075, 0.11), smoothstep(1.4, -1.4, p.y));
		vec2 m = p - vec2(0.33, 0.62);
		float mr = length(m);
		vec3 mo = vec3(0.85, 0.92, 0.88) * (0.75 + 0.35 * vnoise(m * 7.0));
		c += vec3(0.20, 0.35, 0.42) * exp(-mr * 2.2) * 0.6;
		c = mix(c, mo, smoothstep(0.27, 0.25, mr));
		float cl = vnoise(vec2(p.x * 1.2 - clock * 0.22, p.y * 2.6)) * 0.6 + vnoise(vec2(p.x * 2.9 - clock * 0.35, p.y * 5.5 + 4.0)) * 0.4;
		c = mix(c, vec3(0.055, 0.10, 0.14) * (0.5 + exp(-mr * 1.6) * 2.0), smoothstep(0.48, 0.72, cl) * 0.85);
		c += vec3(0.7, 0.85, 1.0) * bolt * (0.35 + 0.8 * cl);
		float bx = p.x + 0.05 * p.y + 0.11 * sin(p.y * 5.0) - 0.75 + 0.04 * sin(clock * 0.8), b2 = abs(p.y + 0.3 - 0.55 * p.x - 0.10 * sin(p.x * 9.0) - 0.03 * sin(clock * 1.1)), b3 = abs(p.y - 0.25 + 0.75 * p.x - 0.09 * sin(p.x * 11.0) - 0.03 * sin(clock * 1.3 + 1.0));
		float tr = min(min(abs(bx) - 0.07, b2 - 0.030 * smoothstep(-0.8, 0.8, p.x)), b3 - 0.022 * smoothstep(-0.9, 0.7, p.x));
		c = mix(c, vec3(0.003, 0.006, 0.010), smoothstep(0.02, -0.01, tr));
		float rn = smoothstep(0.86, 0.95, vnoise(vec2(p.x * 40.0 + p.y * 6.0, p.y * 3.0 + clock * 14.0)));
		c += vec3(0.15, 0.25, 0.30) * rn * 0.35;
		ALBEDO = shown(c);
	}
}
