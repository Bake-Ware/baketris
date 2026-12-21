shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// ink on skin: the dark in it as hatching, crossed where it is darker, round the forms
	vec2 wb = (vec2(pn(px / 34.0), pn(px / 34.0 + 40.0)) - 0.5) * 2.4;
	vec2 u = uv + wb / vec2(1280.0, 800.0);
	vec3 m = textureLod(TEXTURE, u, 0.0).rgb;
	float w = in_play(uv, 0.006);
	vec3 skin = vec3(0.90, 0.80, 0.62);
	float st = pn(uv * vec2(5.0, 3.5)) * 0.6 + pn(uv * vec2(17.0, 11.0)) * 0.4;
	float fi = pn(px * vec2(0.35, 1.2)) ;
	skin *= 0.90 + 0.12 * st + 0.03 * (fi - 0.5);
	skin = mix(skin, vec3(0.62, 0.42, 0.22), smoothstep(0.62, 0.95, pn(uv * 3.0 + 7.0)) * 0.35);
	vec2 ed = min(uv, 1.0 - uv) * vec2(1.6, 1.0);
	skin *= 0.62 + 0.38 * smoothstep(0.0, 0.10, min(ed.x, ed.y) + 0.03 * pn(px / 26.0));
	vec2 o = vec2(1.4) / vec2(1280.0, 800.0);
	float lx = lum(textureLod(TEXTURE, u + vec2(o.x, 0.0), 0.0).rgb) - lum(textureLod(TEXTURE, u - vec2(o.x, 0.0), 0.0).rgb);
	float ly = lum(textureLod(TEXTURE, u + vec2(0.0, o.y), 0.0).rgb) - lum(textureLod(TEXTURE, u - vec2(0.0, o.y), 0.0).rgb);
	float l = lum(m) / 0.72;                                   // one is the bare skin
	float pr = 0.75 + 0.5 * pn(px * 0.18);
	float h1 = smoothstep(0.62, 0.30, abs(fract((px.x + px.y) / 7.0) - 0.5) * 2.0 + (1.0 - pr) * 0.3);
	float h2 = smoothstep(0.62, 0.30, abs(fract((px.x - px.y * 0.8) / 7.0) - 0.5) * 2.0);
	float h3 = smoothstep(0.62, 0.30, abs(fract((px.x * 0.35 + px.y) / 6.0) - 0.5) * 2.0);
	float ink = h1 * smoothstep(0.82, 0.60, l) + h2 * smoothstep(0.56, 0.36, l) + h3 * smoothstep(0.36, 0.16, l);
	ink = clamp(ink * 0.62, 0.0, 0.9) * (1.0 - w);
	ink = max(ink, smoothstep(0.16, 0.45, length(vec2(lx, ly))) * 0.85 * (1.0 - w * 0.85));
	vec3 hue = m / (max(m.r, max(m.g, m.b)) + 0.01);
	vec3 base = skin / vec3(0.90, 0.80, 0.62);
	vec3 drawn = mix(skin, skin * hue / vec3(1.0, 0.90, 0.75), 0.55 * smoothstep(0.1, 0.5, length(hue - vec3(1.0, 0.9, 0.72))));
	c = mix(drawn, m * base, w);
	c = mix(c, vec3(0.20, 0.10, 0.05), ink);
	COLOR = vec4(world(c, UV), 1.0);
}
