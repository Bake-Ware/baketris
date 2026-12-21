shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// by candle: it gutters, the dark comes in, and what is light leaves a trail going up
	float w = in_play(uv, 0.02);
	float T = clock;
	float fl = 0.5 + 0.28 * sin(T * 7.0) * sin(T * 4.3 + 1.0) + 0.22 * pn(vec2(T * 6.0, 1.0));
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	vec3 gh = vec3(0.0);
	for (int i = 1; i <= 6; i++) {
		float fi = float(i);
		vec2 o = vec2(sin(uv.y * 24.0 + T * 2.0 + fi * 0.9) * 0.0018 * fi, fi * 0.0060 * (1.0 + 0.35 * heat));
		gh += max(textureLod(TEXTURE, uv + o, 0.0).rgb - 0.52, 0.0) * (1.0 - fi / 7.0);
	}
	c += gh * vec3(0.16, 0.10, 0.22) * (1.0 - 0.6 * w) * (1.0 + 0.3 * heat);
	vec2 d = (uv - 0.5) * vec2(1.35, 1.0);
	float r = length(d) + 0.03 * (pn(vec2(atan(d.y, d.x) * 3.0, T * 2.0)) - 0.5);
	c *= mix(1.0, smoothstep(1.02, 0.34, r) * (0.86 + 0.28 * fl) + 0.10, 0.85 * (1.0 - 0.7 * w));
	c = mix(c, c * vec3(1.12, 0.94, 0.86), 0.5 * (1.0 - w));
	// cobweb in the corners
	vec2 cr = min(uv, 1.0 - uv) * vec2(1.6, 1.0);
	cr = vec2(cr.x, cr.y);
	float rr = length(cr), an = atan(cr.y, cr.x);
	float k = abs(fract(an * 3.2) - 0.5);
	float sag = rr * (1.0 + 0.10 * cos((fract(an * 3.2) - 0.5) * 3.1416 * 2.0));
	float web = smoothstep(0.0035 / (rr + 0.03), 0.0, abs(k - 0.5) * 0.5 ) * 0.0 + smoothstep(0.012, 0.004, (0.5 - k) * rr) + smoothstep(0.05, 0.02, abs(fract(sag * 22.0) - 0.5));
	c += vec3(0.75, 0.72, 0.80) * web * smoothstep(0.26, 0.10, rr) * 0.22 * (1.0 - w) * step(uv.y, 0.5);
	COLOR = vec4(world(c, UV), 1.0);
}
