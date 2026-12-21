shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// noon over sand: it lies, it shakes; the wind has grains in it
	float low = smoothstep(0.35, 0.95, uv.y);
	vec2 u = uv;
	u.x += (pn(vec2(uv.x * 30.0, uv.y * 80.0 - TIME * 4.0)) - 0.5) * 0.008 * low * (1.0 - w) * (0.7 + 0.4 * heat);
	u.y += (pn(vec2(uv.x * 14.0, uv.y * 50.0 + TIME * 2.5)) - 0.5) * 0.006 * low * (1.0 - w);
	c = textureLod(TEXTURE, u, 0.0).rgb;
	float l = lum(c);
	c = mix(c, c * vec3(1.08, 1.0, 0.89) + vec3(0.02, 0.01, 0.0), 0.65 * (1.0 - 0.5 * w));
	c = mix(c, clamp((c - 0.45) * 1.20 + 0.46, 0.0, 1.4), 0.6 * (1.0 - w));
	float gust = pn(vec2(uv.x * 2.0 - TIME * 0.7 * (1.0 + 0.5 * heat), uv.y * 4.0)) ;
	vec2 q = vec2(uv.x * 9.0 - TIME * 3.0 * (1.0 + 0.5 * heat) + uv.y * 3.0, uv.y * 70.0 + 2.0 * sin(uv.x * 6.0 + TIME));
	float sd = smoothstep(0.62, 0.95, pn(q)) * smoothstep(0.35, 0.8, gust);
	c = mix(c, vec3(0.96, 0.78, 0.50), sd * 0.34 * (1.0 - w) * (0.4 + 0.6 * low));
	vec2 p = px / vec2(22.0, 9.0);
	p.x -= TIME * 16.0 * (1.0 + 0.4 * heat); p.y += TIME * 1.2;
	float gr = step(0.965, ph(floor(p))) * step(length((fract(p) - 0.5) * vec2(0.6, 1.0)), 0.22);
	c = mix(c, vec3(1.0, 0.88, 0.62), gr * 0.40 * (1.0 - w));
	vec2 sn = (uv - vec2(0.80, 0.10)) * vec2(1.6, 1.0);
	c += vec3(1.0, 0.85, 0.55) * exp(-length(sn) * 3.2) * 0.34 * (1.0 + 0.15 * heat) * (1.0 - 0.7 * w);
	COLOR = vec4(world(c, UV), 1.0);
}
