shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// rain on the visor
	float w = in_play(uv, 0.015);
	vec2 R = vec2(1280.0, 800.0);
	vec2 off = vec2(0.0);
	float wet = 0.0;
	float T = clock * 0.8 + heat_t * 0.25;
	for (int L = 0; L < 2; L++) {
		float sz = L == 0 ? 74.0 : 40.0;
		vec2 p = px / sz;
		float col_ = floor(p.x);
		p.y -= T * (0.45 + 0.5 * ph(vec2(col_, float(L)))) * (L == 0 ? 1.0 : 0.55) + ph(vec2(col_, 7.0)) * 9.0;
		vec2 id = floor(p), f = fract(p) - 0.5;
		float on = step(0.62, ph(id + float(L) * 31.0));
		vec2 ct = (vec2(ph(id + 3.0), ph(id + 8.0)) - 0.5) * 0.5;
		vec2 d = (f - ct) * vec2(1.0, 0.8);
		float r = 0.13 + 0.10 * ph(id + 5.0);
		float m = smoothstep(r, r * 0.6, length(d)) * on;
		off += d / max(r, 0.01) * m * 0.020 * vec2(1.0, 1.6);
		wet = max(wet, m);
		float tr = smoothstep(0.06, 0.0, abs(f.x - ct.x)) * step(f.y, ct.y) * on * 0.5;     // its track
		off += vec2((f.x - ct.x) * tr * 0.05, 0.0);
	}
	off *= 1.0 - w;
	float ab = 0.0012 + 0.0012 * heat * beat;
	vec2 u = uv - off;
	vec2 da = (uv - 0.5) * ab * 2.0 * (1.0 - 0.6 * w);
	c = vec3(textureLod(TEXTURE, u + da, 0.0).r, textureLod(TEXTURE, u, 0.0).g, textureLod(TEXTURE, u - da, 0.0).b);
	vec3 g = vec3(0.0);
	for (int i = 0; i < 6; i++) { float a = float(i) * 1.0472; g += max(textureLod(TEXTURE, u + vec2(cos(a), sin(a)) * 11.0 / R, 0.0).rgb - 0.5, 0.0); }
	c += g * 0.11;
	float l = lum(c);
	c = mix(c, c * mix(vec3(0.80, 1.02, 1.18), vec3(1.14, 0.94, 1.06), smoothstep(0.1, 0.7, l)), 0.6 * (1.0 - 0.7 * w));
	c += wet * (1.0 - w) * 0.035;
	float st = floor(clock * 12.0);
	float row = floor(uv.y * 60.0);
	float gl = step(0.988, ph(vec2(row, st))) * smoothstep(1.8, 3.0, heat) * (1.0 - w);
	c = mix(c, textureLod(TEXTURE, uv + vec2((ph(vec2(row, st + 4.0)) - 0.5) * 0.08, 0.0), 0.0).brg, gl * 0.8);
	COLOR = vec4(world(c, UV), 1.0);
}
