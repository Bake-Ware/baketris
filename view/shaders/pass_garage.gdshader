shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// a photocopied flyer under a lamp that swings
	float T = clock;
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	vec2 lp = vec2(0.22 + 0.07 * sin(T * 1.1 + heat_t * 0.25), 0.25);
	float r = length((uv - lp) * vec2(1.6, 1.0));
	float pool = exp(-r * 1.5);
	float l = lum(c);
	vec3 hard = clamp((c - 0.5) * 1.28 + 0.50, 0.0, 1.0);
	hard = mix(vec3(lum(hard)), hard, 0.80);
	float ton = pn(px * 0.45) * 0.6 + ph(floor(px / 1.6)) * 0.4;
	hard *= 1.0 - smoothstep(0.50, 0.12, l) * smoothstep(0.35, 0.75, ton) * 0.45;
	hard *= 1.14;
	hard += vec3(0.36, 0.22, 0.10) * pool * (0.10 + 0.45 * l) * (1.0 + 0.15 * heat);
	float st = floor(T * 9.0);
	float scr = smoothstep(0.0016, 0.0, abs(uv.x - ph(vec2(st, 1.0)) + 0.01 * pn(vec2(uv.y * 20.0, st)))) * step(0.7, ph(vec2(st, 2.0)));
	hard += scr * 0.16;
	vec2 e = min(uv, 1.0 - uv) * vec2(1.6, 1.0);
	float torn = min(e.x, e.y) - 0.012 - 0.030 * pn(px / 30.0) * pn(px / 9.0);
	hard = mix(hard * 0.15, hard, smoothstep(-0.004, 0.012, torn));
	c = mix(hard, c * 1.04, w);
	COLOR = vec4(world(c, UV), 1.0);
}
