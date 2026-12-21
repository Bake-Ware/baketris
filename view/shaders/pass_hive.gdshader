shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// an eye of many eyes: each of its facets a little off from the next
	vec2 h = px / vec2(46.0, 39.8);
	float odd = mod(floor(h.y), 2.0);
	vec2 a = vec2(floor(h.x - 0.5 * odd) + 0.5 * odd + 0.5, floor(h.y) + 0.5);
	vec2 best = a;
	float bd = 99.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { float ry = floor(h.y) + float(y); float o2 = 0.5 * mod(ry, 2.0); vec2 k = vec2(floor(h.x - o2) + float(x) + 0.5 + o2, ry + 0.5); vec2 dd = (h - k) * vec2(46.0, 39.8); float q = dot(dd, dd); if (q < bd) { bd = q; best = k; } }
	vec2 ct = best * vec2(46.0, 39.8) / R;
	vec2 of = uv - ct;
	float str = smoothstep(0.17, 0.40, abs(uv.x - 0.5)) * (1.0 - w);
	float swell = 0.5 + 0.5 * sin(clock * 1.5 + ct.x * 20.0 + ct.y * 14.0);
	c = textureLod(TEXTURE, uv + of * 0.45 * str * (0.6 + 0.4 * swell), 0.0).rgb;
	vec2 rd = abs((h - best) * vec2(46.0, 39.8));
	float hx = max(rd.x, rd.x * 0.5 + rd.y * 0.866);
	float edge_ = smoothstep(19.0, 22.5, hx);
	c *= 1.0 - 0.34 * edge_ * str;
	c += vec3(1.0, 0.72, 0.22) * smoothstep(10.0, 0.0, length((h - best) * vec2(46.0, 39.8) + vec2(7.0, 7.0))) * 0.10 * str * (0.6 + 0.5 * swell + 0.3 * heat);
	c = mix(c, c * vec3(1.08, 0.98, 0.78), 0.6 * (1.0 - w));
	vec3 s = vec3(0.0);
	for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854; s += max(textureLod(TEXTURE, uv + vec2(cos(a), sin(a)) * (i % 2 == 0 ? 6.0 : 13.0) / R, 0.0).rgb - 0.6, 0.0); }
	c += s * vec3(0.07, 0.05, 0.018) * mix(1.0, 0.3, w);
	COLOR = vec4(world(c, UV), 1.0);
}
