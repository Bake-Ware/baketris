shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// the lagoon's near shore: clear water over sand, the last of each wave running up the beach and sinking in
uniform float erupt = 0.0;
uniform float wave = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float T = clock * 0.55;
	float edge = -7.6 + 0.9 * sin(p.x * 0.22 + 1.0) + 0.5 * sin(p.x * 0.55 + T * 0.3) + 0.8 * sin(T) + 2.2 * wave;      // where the water ends just now
	float wet = -7.6 + 0.9 * sin(p.x * 0.22 + 1.0) + 1.6;
	float n = vnoise(p * vec2(1.6, 4.0)), g = ihash(floor(p * 26.0));
	vec3 sand = mix(vec3(0.26, 0.105, 0.050), vec3(0.62, 0.32, 0.14), 0.40 + 0.45 * n) * (0.86 + 0.22 * g);
	sand *= 0.88 + 0.14 * sin(p.y * 9.0 + 2.0 * vnoise(p * 0.7) * 3.0);
	float dw = p.y - wet + (n - 0.5) * 0.8;
	sand = mix(sand * vec3(0.52, 0.44, 0.46), sand, smoothstep(-0.4, 0.5, dw));
	// shells
	vec2 i = floor(p * vec2(1.1, 1.6));
	float h = ihash(i + 31.0);
	vec2 e = (fract(p * vec2(1.1, 1.6)) - 0.5 - 0.3 * vec2(sin(h * 40.0), cos(h * 60.0))) / vec2(1.1, 1.6);
	float r = length(e * vec2(1.0, 1.7)) / 0.13;
	if (h > 0.80 && r < 1.0) sand = mix(vec3(0.95, 0.72, 0.62), vec3(1.0, 0.94, 0.86), fract(h * 57.0)) * (0.65 + 0.35 * step(0.35, fract(atan(e.y + 0.08, e.x) * 3.5))) * (1.1 - 0.4 * r);
	float dep = edge - p.y;                                             // how far out from the edge
	float cx = inoise(vec2(p.x * 1.3 + clock * 0.35, p.y * 2.1)), cy = inoise(vec2(p.x * 1.1 - clock * 0.3 + 5.0, p.y * 2.4 + clock * 0.2));
	float net = pow(max(1.0 - abs(cx - cy) * 1.6, 0.0), 7.0);
	vec3 sea = mix(sand * vec3(0.55, 0.92, 0.80), mix(vec3(0.010, 0.20, 0.19), vec3(0.008, 0.10, 0.14), smoothstep(4.0, 16.0, dep)), smoothstep(0.0, 4.0, dep));
	sea += vec3(0.55, 0.62, 0.38) * net * 0.30 * smoothstep(12.0, 1.0, dep);
	sea += vec3(1.0, 0.36, 0.09) * smoothstep(0.60, 0.78, cx * 0.6 + cy * 0.4 + 0.10 * smoothstep(-6.0, -22.0, p.x)) * (0.55 + 0.6 * erupt);
	float foam = smoothstep(0.55, 0.0, abs(dep - 0.16) - 0.10 + 0.5 * (vnoise(vec2(p.x * 3.0, p.y * 5.0 + clock * 0.4)) - 0.4));
	foam = max(foam, 0.55 * smoothstep(0.50, 0.75, vnoise(vec2(p.x * 1.6, p.y * 5.0 - clock * 0.9))) * smoothstep(0.40, 0.0, abs(dep - 2.6 - 0.8 * sin(T * 1.3 + p.x * 0.1))));
	vec3 c = mix(sand, sea, smoothstep(-0.06, 0.06, dep));
	c = mix(c, vec3(0.85, 0.62, 0.48), clamp(foam, 0.0, 1.0) * step(-0.5, dep) * 0.90);
	c *= 1.0 - 0.32 * mood.y;
	c = mix(c, c * vec3(1.0, 0.52, 0.36), clamp(erupt * 0.6 + mood.x * 0.4, 0.0, 0.8));
	ALBEDO = shown(c);
}
