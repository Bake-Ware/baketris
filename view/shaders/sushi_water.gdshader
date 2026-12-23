shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// the canal along the counter: shallow, over dark stones, the lanterns lying in it; it runs faster the more goes on
uniform float drive = 0.0;
uniform float wave = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float run = clock * 1.1 + heat_t * 0.55;
	vec2 a = vec2(inoise(vec2(p.x * 0.9 - run, p.y * 2.2)), inoise(vec2(p.x * 1.7 - run * 1.25 + 7.0, p.y * 3.1 + clock * 0.2)));
	float r = a.x * 0.6 + a.y * 0.4;
	// stones on its bed, seen through it
	vec2 s = (p + (a - 0.5) * 0.35) * vec2(1.1, 1.7);
	vec2 i = floor(s);
	float h = ihash(i);
	vec2 e = fract(s) - 0.5 - 0.2 * vec2(sin(h * 40.0), cos(h * 60.0));
	float st = smoothstep(0.42, 0.30, length(e * vec2(1.0, 1.2)));
	vec3 bed = mix(vec3(0.010, 0.030, 0.034), mix(vec3(0.05, 0.075, 0.07), vec3(0.11, 0.09, 0.07), h), st * (0.6 + 0.4 * e.y));
	float net = smoothstep(0.10, 0.0, abs(a.x - a.y * 0.9 - 0.02));
	vec3 c = bed * 1.2 + vec3(0.10, 0.20, 0.18) * net * net * 0.5;
	// what hangs over it, broken up by the ripples
	float l = 0.0;
	for (int k = 0; k < 4; k++) {
		float x = k == 0 ? -17.2 : k == 1 ? 17.0 : k == 2 ? -11.0 : 11.2;
		float dx = p.x - x + (r - 0.5) * 5.0;
		l += exp(-dx * dx * 0.32);
	}
	c += vec3(1.0, 0.20, 0.05) * l * smoothstep(0.42, 0.62, r) * (0.55 + 0.12 * beat * heat + 0.5 * mood.w + drive * 0.7);
	c += vec3(1.0, 0.55, 0.28) * smoothstep(0.64, 0.80, r) * 0.30;
	float foam = smoothstep(0.55, 0.85, inoise(vec2(p.x * 1.3 - run * 1.6, p.y * 5.0)) + 0.25 * drive + 0.5 * wave - 0.12 + 0.3 * smoothstep(0.35, 0.0, min(UV.y, 1.0 - UV.y)));
	c = mix(c, vec3(0.62, 0.66, 0.62), foam * (0.10 + 0.40 * drive + 0.6 * wave));
	ALBEDO = shown(c);
}
