shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// coloured light from above, in shafts and in leaded pieces on the floor of the air
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	vec2 s0 = vec2(0.5, 0.02);
	vec2 d = (uv - s0) * vec2(1.6, 1.0);
	float an = atan(d.x, d.y), r = length(d);
	float seg = floor(an * 9.0 + 0.15 * sin(clock * 0.2));
	vec3 lc = 0.5 + 0.5 * cos(6.2832 * (ph(vec2(seg, 3.0)) + 0.04 * clock + vec3(0.0, 0.33, 0.67)));
	float shf = smoothstep(0.05, 0.35, pn(vec2(an * 14.0 + clock * 0.05, 2.0)) - 0.35) * exp(-r * 1.1) * smoothstep(1.5, 0.8, abs(an));
	float du = 0.65 + 0.35 * pn(uv * vec2(14.0, 9.0) + vec2(clock * 0.1, -clock * 0.06));
	c += lc * shf * du * (0.34 + 0.10 * heat + 0.12 * beat * heat * 0.4) * (1.0 - 0.8 * w);
	vec2 p = uv * vec2(12.8, 8.0);
	vec2 i2 = floor(p), f = fract(p);
	float a1 = 9.0, a2 = 9.0; vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); float q = length(g + 0.15 + 0.7 * vec2(ph(i2 + g), ph(i2 + g + 31.0)) - f); if (q < a1) { a2 = a1; a1 = q; id = i2 + g; } else if (q < a2) a2 = q; }
	vec2 e = min(uv, 1.0 - uv) * vec2(1.6, 1.0);
	float k = smoothstep(0.16, 0.06, min(e.x, e.y) + 0.05 * (ph(id) - 0.5)) * (1.0 - w);
	vec3 gc = 0.5 + 0.5 * cos(6.2832 * (ph(id + 4.0) + vec3(0.0, 0.33, 0.67)));
	gc = mix(gc, vec3(gc.b, gc.r * 0.3, gc.g), 0.3);
	c = mix(c, gc * (0.10 + 0.75 * lum(c) + 0.10 * (0.5 + 0.5 * sin(clock + ph(id) * 6.0)) + 0.05 * heat), k * 0.80);
	c = mix(c, vec3(0.012), smoothstep(0.09, 0.05, a2 - a1) * k);
	vec3 s = vec3(0.0);
	for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854; s += max(textureLod(TEXTURE, uv + vec2(cos(a), sin(a)) * (i % 2 == 0 ? 7.0 : 15.0) / R, 0.0).rgb - 0.50, 0.0); }
	c += s * vec3(0.06, 0.055, 0.075);
	COLOR = vec4(world(c, UV), 1.0);
}
