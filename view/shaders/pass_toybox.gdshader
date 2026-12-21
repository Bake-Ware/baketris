shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// a toy camera: soft corners, loud colours, light getting in at the side
	vec2 d = (uv - 0.5) * vec2(1.6, 1.0);
	float r = length(d);
	float bl = smoothstep(0.34, 0.95, r) * 5.0 * (1.0 - w);
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	if (bl > 0.2) { vec3 t = vec3(0.0); for (int i = 0; i < 10; i++) { float a = float(i) * 2.4, k = sqrt((float(i) + 0.5) / 10.0) * bl; t += textureLod(TEXTURE, uv + vec2(cos(a), sin(a)) * k / R, 0.0).rgb; } c = t / 10.0; }
	c = mix(vec3(lum(c)), c, 1.0 + 0.38 * (1.0 - 0.7 * w));
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.40 * (1.0 - 0.6 * w));
	float lk = smoothstep(0.75, 0.0, length((uv - vec2(1.02, 0.15 + 0.05 * sin(clock * 0.4))) * vec2(1.6, 0.8))) + 0.7 * smoothstep(0.6, 0.0, length((uv - vec2(-0.02, 0.85)) * vec2(1.6, 0.8)));
	c += vec3(0.55, 0.22, 0.10) * lk * (0.45 + 0.12 * heat + 0.15 * beat * heat * 0.4) * (1.0 - w);
	// round spots of colour drifting by
	for (int i = 0; i < 6; i++) { float fi = float(i); vec2 p = vec2(fract(ph(vec2(fi, 1.0)) + 0.010 * clock * (ph(vec2(fi, 4.0)) - 0.5)), fract(ph(vec2(fi, 2.0)) - (clock + heat_t) * 0.012)); float q = length((uv - p) * vec2(1.6, 1.0)); float rr = 0.04 + 0.05 * ph(vec2(fi, 3.0)); c += (0.5 + 0.5 * cos(6.2832 * (fi * 0.17 + vec3(0.0, 0.33, 0.67)))) * smoothstep(rr, rr * 0.9, q) * 0.055 * (1.0 - w); }
	c *= 1.0 - 0.38 * smoothstep(0.55, 1.0, r) * (1.0 - w);
	c += (ph(px + floor(clock * 12.0)) - 0.5) * 0.022;
	COLOR = vec4(world(c, UV), 1.0);
}
