shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// under the glass: lamps chasing round the edge, the room's lights lying across it
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	vec3 s = vec3(0.0);
	for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854; s += max(textureLod(TEXTURE, uv + vec2(cos(a), sin(a)) * (i % 2 == 0 ? 7.0 : 15.0) / R, 0.0).rgb - 0.55, 0.0); }
	c += s * 0.075 * mix(1.0, 0.25, w);
	vec2 e = min(px, R - px);
	float d = min(e.x, e.y);
	float along = e.y < e.x ? px.x : px.y + 1280.0;
	float n = floor(along / 32.0);
	vec2 lp = e.y < e.x ? vec2(mod(px.x, 32.0) - 16.0, e.y - 13.0) : vec2(mod(px.y, 32.0) - 16.0, e.x - 13.0);
	float lit = step(0.5, fract((n - floor((clock * 5.0 + heat_t * 4.0))) / 3.0 + 0.01)) ;
	lit = mod(n + floor((clock * 5.0 + heat_t * 4.0)), 3.0) < 1.0 ? 1.0 : 0.12;
	vec3 lc = mod(n, 2.0) < 1.0 ? vec3(1.0, 0.82, 0.35) : vec3(1.0, 0.30, 0.55);
	float b = smoothstep(7.5, 5.5, length(lp));
	c = mix(c, c * 0.25, smoothstep(26.0, 24.0, d) * 0.85);
	c = mix(c, lc * (0.25 + 0.9 * lit), b);
	c += lc * exp(-length(lp) * 0.11) * lit * 0.34 * step(d, 60.0);
	vec2 q = (uv - 0.5) * vec2(1.6, 1.0);
	float st = q.x * 0.8 + q.y;
	float gl = smoothstep(0.10, 0.0, abs(st - 0.42 - 0.04 * sin(clock * 0.3))) + 0.6 * smoothstep(0.03, 0.0, abs(st - 0.62));
	c += vec3(0.85, 0.80, 1.0) * gl * 0.075 * (1.0 - 0.6 * w);
	c = mix(vec3(lum(c)), c, 1.10);
	COLOR = vec4(world(c, UV), 1.0);
}
