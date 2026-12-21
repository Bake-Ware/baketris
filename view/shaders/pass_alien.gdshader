shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// another sun's light: colours slide as they brighten, and spores hang close to the eye
	float w = in_play(uv, 0.02);
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	float l = lum(c);
	float ph_ = l * 2.6 + length((uv - 0.5) * vec2(1.6, 1.0)) * 1.6 - TIME * 0.12;
	vec3 film = 0.5 + 0.5 * cos(6.2832 * (ph_ + vec3(0.0, 0.33, 0.67)));
	c = mix(c, c * (0.55 + 0.95 * film), 0.22 * (1.0 - 0.85 * w) * (1.0 + 0.3 * heat));
	vec3 gl = vec3(0.0);
	for (int i = 0; i < 6; i++) { float a = float(i) * 1.0472; gl += max(textureLod(TEXTURE, uv + vec2(cos(a), sin(a)) * 12.0 * o, 0.0).rgb - 0.45, 0.0); }
	c += gl * vec3(0.07, 0.12, 0.13);
	for (int i = 0; i < 9; i++) {
		float fi = float(i);
		vec2 p = vec2(fract(ph(vec2(fi, 1.0)) + 0.03 * sin(TIME * 0.2 + fi)), fract(ph(vec2(fi, 2.0)) - TIME * (0.012 + 0.01 * ph(vec2(fi, 3.0))) * (1.0 + 0.6 * heat)));
		float r = 0.014 + 0.026 * ph(vec2(fi, 4.0));
		float d = length((uv - p) * vec2(1.6, 1.0));
		c += mix(vec3(0.2, 1.0, 0.8), vec3(1.0, 0.4, 0.9), ph(vec2(fi, 5.0))) * (smoothstep(r, r * 0.82, d) * 0.07 + smoothstep(r * 0.14, 0.0, abs(d - r * 0.88)) * 0.10) * (1.0 - w);
	}
	COLOR = vec4(world(c, UV), 1.0);
}
