shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// brushed: wet edges, washes that pool, a paper with threads in it
	vec2 o = vec2(1.6) / R;
	vec2 wb = (vec2(pn(px / 30.0), pn(px / 30.0 + 50.0)) - 0.5) * 3.0 / R * (1.0 - w);
	vec2 u = uv + wb;
	vec3 m = textureLod(TEXTURE, u, 0.0).rgb;
	vec3 av = 0.25 * (textureLod(TEXTURE, u + o * 2.2, 0.0).rgb + textureLod(TEXTURE, u - o * 2.2, 0.0).rgb + textureLod(TEXTURE, u + o * vec2(2.2, -2.2), 0.0).rgb + textureLod(TEXTURE, u + o * vec2(-2.2, 2.2), 0.0).rgb);
	float gx = lum(textureLod(TEXTURE, u + vec2(o.x, 0.0), 0.0).rgb) - lum(textureLod(TEXTURE, u - vec2(o.x, 0.0), 0.0).rgb);
	float gy = lum(textureLod(TEXTURE, u + vec2(0.0, o.y), 0.0).rgb) - lum(textureLod(TEXTURE, u - vec2(0.0, o.y), 0.0).rgb);
	float e = length(vec2(gx, gy));
	vec3 washc = mix(m, av, 0.75);
	float l = lum(washc);
	float pool = 0.86 + 0.28 * pn(px / 70.0) * pn(px / 23.0) * 2.0;
	vec3 paper = vec3(0.93, 0.89, 0.83);
	vec3 lift = mix(washc, paper * (0.35 + 0.75 * l) + (washc - l) * 1.5, 0.34) * pool;
	lift = mix(lift, lift * vec3(0.96, 0.97, 1.03), 0.5);
	float dry = 0.55 + 0.45 * step(0.35, pn(px * vec2(0.9, 0.16)));
	vec3 inked = mix(lift, vec3(0.055, 0.05, 0.07), smoothstep(0.10, 0.34, e) * 0.85 * dry);
	float thr = smoothstep(0.02, 0.0, abs(pn(px / 46.0) - 0.5)) * 0.06 + (ph(floor(px / 1.5)) - 0.5) * 0.025;
	inked *= 1.0 + thr;
	c = mix(inked, m, w);
	vec2 ed = min(uv, 1.0 - uv) * vec2(1.6, 1.0);
	c = mix(c, paper, smoothstep(0.06, 0.0, min(ed.x, ed.y) - 0.06 * pn(px / 40.0)) * 0.55 * (1.0 - w));
	COLOR = vec4(world(c, UV), 1.0);
}
