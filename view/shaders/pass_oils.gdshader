shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// the picture painted over again: broad strokes, then small ones where there is something
	vec2 R = vec2(1280.0, 800.0);
	float w = in_play(uv, 0.012);
	vec3 raw = textureLod(TEXTURE, uv, 0.0).rgb;
	c = raw;
	float hgt = 0.5;
	for (int L = 0; L < 2; L++) {
		float sz = L == 0 ? 17.0 : 8.5;
		vec2 g = px / sz;
		vec2 base = floor(g);
		float best = -1.0;
		for (int y = 0; y < 2; y++) for (int x = 0; x < 2; x++) {
			vec2 id = base + vec2(float(x), float(y)) - step(fract(g), vec2(0.5));
			vec2 jit = vec2(ph(id + float(L) * 91.0), ph(id + 17.0 + float(L) * 91.0)) - 0.5;
			vec2 ct = (id + 0.5 + jit * 0.8) * sz;
			vec3 a = textureLod(TEXTURE, ct / R, 0.0).rgb;
			float an = pn(ct / 95.0 + float(L) * 3.0) * 6.5 + (ph(id + 5.0) - 0.5) * 0.7;
			vec2 d = px - ct;
			d = mat2(vec2(cos(an), -sin(an)), vec2(sin(an), cos(an))) * d / sz;
			float br = pn(vec2(d.x * 2.0 + id.x * 9.0, d.y * 11.0 + id.y * 7.0));
			float m = smoothstep(0.95, 0.72, abs(d.x) + (br - 0.5) * 0.3) * smoothstep(0.52, 0.40, abs(d.y));
			float pr = ph(id + 31.0);
			if (m > 0.05 && pr > best) {
				float keep = L == 0 ? 1.0 : smoothstep(0.02, 0.12, length(a - c) + 0.03);
				c = mix(c, a * (0.93 + 0.14 * br), m * keep * (1.0 - w));
				hgt = mix(hgt, br, m * keep);
				best = pr;
			}
		}
	}
	float lit = dFdx(hgt) * -1.2 + dFdy(hgt) * -1.2;
	c *= 1.0 + clamp(lit, -0.16, 0.22) * (1.0 - w * 0.9);
	vec2 cv = abs(fract(px / 3.0) - 0.5);
	c *= 0.975 + 0.04 * max(cv.x, cv.y);
	COLOR = vec4(world(c, UV), 1.0);
}
