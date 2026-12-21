shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// rain across the glass, and lightning: drawn, branched, the sky with it
	float T = clock * 0.55 + heat_t * 0.30;
	float id = floor(T), f = fract(T);
	float go = step(ph(vec2(id, 3.0)), 0.55 + 0.12 * heat);
	float fl = (exp(-f * 9.0) + 0.6 * exp(-abs(f - 0.16) * 40.0)) * go;
	vec2 p = px / vec2(6.0, 90.0);
	p.x += px.y * 0.012;
	float col_ = floor(p.x);
	float y = p.y - clock * (5.0 + 3.0 * ph(vec2(col_, 1.0)));
	float drop = step(0.90 - 0.03 * heat, ph(vec2(col_, floor(y)))) * smoothstep(0.0, 0.8, fract(y)) * step(abs(fract(p.x) - 0.5), 0.14);
	vec2 u = uv + vec2(0.0025, 0.004) * drop * (1.0 - w);
	c = textureLod(TEXTURE, u, 0.0).rgb;
	float l = lum(c);
	c = mix(c, mix(vec3(l) * vec3(0.78, 0.92, 1.14), c, 0.78), 0.8 * (1.0 - w));
	c = mix(c, clamp((c - 0.35) * 1.22 + 0.33, 0.0, 1.5), 0.6 * (1.0 - w));
	c += vec3(0.55, 0.68, 0.85) * drop * 0.12 * (1.0 - 0.75 * w);
	float bx = ph(vec2(id, 1.0));
	bx = bx < 0.5 ? 0.06 + bx * 0.5 : 0.44 + bx * 0.5;
	float path = bx + (pn(vec2(uv.y * 9.0, id)) - 0.5) * 0.12 + (pn(vec2(uv.y * 34.0, id + 5.0)) - 0.5) * 0.035 + (pn(vec2(uv.y * 110.0, id)) - 0.5) * 0.010;
	float len = 0.45 + 0.4 * ph(vec2(id, 7.0));
	float dd = abs(uv.x - path) * 1.6;
	float bolt = (exp(-dd * 900.0) * 1.8 + exp(-dd * 60.0) * 0.35) * step(uv.y, len);
	float by = 0.22 + 0.25 * ph(vec2(id, 9.0));
	float br = abs(uv.x - path - (uv.y - by) * (ph(vec2(id, 8.0)) - 0.5) * 1.1 - (pn(vec2(uv.y * 40.0, id + 9.0)) - 0.5) * 0.03) * 1.6;
	bolt += (exp(-br * 1200.0) + exp(-br * 110.0) * 0.18) * step(by, uv.y) * step(uv.y, by + 0.26);
	c += vec3(0.75, 0.85, 1.0) * bolt * fl * (1.0 - w);
	c *= 1.0 + fl * 0.40 * (1.0 - 0.75 * w);
	COLOR = vec4(world(c, UV), 1.0);
}
