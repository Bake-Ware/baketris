shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// the air over it boils, and what is bright scorches
	float up = smoothstep(0.0, 1.0, uv.y);
	vec2 u = uv;
	u += (vec2(pn(vec2(uv.x * 22.0, uv.y * 28.0 + clock * 3.2)), pn(vec2(uv.x * 24.0 + 9.0, uv.y * 26.0 + clock * 2.8))) - 0.5) * vec2(0.010, 0.006) * (0.25 + 0.75 * up) * (1.0 - w) * (0.7 + 0.35 * heat);
	c = textureLod(TEXTURE, u, 0.0).rgb;
	vec3 tr = vec3(0.0);
	for (int i = 1; i <= 6; i++) { float fi = float(i); tr += max(textureLod(TEXTURE, u + vec2(sin(uv.y * 40.0 + clock * 4.0 + fi) * 0.0016 * fi, fi * 0.0055), 0.0).rgb - 0.42, 0.0) * (1.0 - fi / 7.0); }
	c += tr * vec3(0.30, 0.13, 0.04) * (1.0 - 0.85 * w) * (1.0 + 0.25 * heat);
	float l = lum(c);
	c = mix(c, c * mix(vec3(1.0, 0.72, 0.60), vec3(1.10, 1.02, 0.86), smoothstep(0.05, 0.6, l)), 0.7 * (1.0 - w));
	float off = 1.0 - w;                                        // (the fire at the edges stays off the play)
	vec2 e = min(uv, 1.0 - uv) * vec2(1.6, 1.0);
	float ch = min(e.x, e.y) - 0.03 - 0.07 * pn(px / 60.0) * (0.8 + 0.2 * sin(clock * 2.0)) ;
	c = mix(c, vec3(0.02, 0.006, 0.003), smoothstep(0.04, -0.02, ch) * 0.85 * off);
	c += vec3(1.0, 0.35, 0.06) * exp(-abs(ch - 0.015) * 90.0) * (0.35 + 0.15 * heat + 0.2 * beat * heat * 0.4) * pn(px / 14.0 + clock) * off;
	COLOR = vec4(world(c, UV), 1.0);
}
