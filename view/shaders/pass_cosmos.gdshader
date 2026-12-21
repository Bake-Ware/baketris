shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// something heavy goes by, and bends what is behind it; the stars have points
	float T = TIME * 0.11 * (1.0 + 0.5 * heat);
	vec2 m = vec2(0.5 + 0.46 * cos(T), 0.5 + 0.34 * sin(T * 1.7));
	vec2 d = (uv - m) * vec2(1.6, 1.0);
	float r = length(d);
	float rs = 0.050 + 0.008 * beat * heat;
	float k = rs * rs * 2.6 / (r * r + 0.0006);
	vec2 u = uv - d / vec2(1.6, 1.0) * min(k, 1.6) * (1.0 - w);
	c = textureLod(TEXTURE, u, 0.0).rgb;
	c *= mix(1.0, smoothstep(rs * 0.82, rs * 1.0, r), 1.0 - w);
	c += (vec3(1.0, 0.75, 0.45) * exp(-abs(r - rs * 1.12) * 190.0) + vec3(0.45, 0.35, 1.0) * exp(-abs(r - rs * 1.7) * 60.0) * 0.5) * (1.0 - w);
	float an = atan(d.y, d.x);
	float di = abs(d.y - d.x * 0.22) ;
	c += vec3(1.0, 0.62, 0.30) * exp(-di * 130.0) * smoothstep(rs * 3.6, rs * 1.0, r) * step(rs * 0.95, r) * (0.6 + 0.4 * sin(an * 9.0 - TIME * 5.0)) * (1.0 - w) * 0.8;
	vec3 s = vec3(0.0);
	for (int i = 1; i <= 4; i++) { float q = float(i) * 4.5, f = 1.0 / float(i); s += (max(textureLod(TEXTURE, u + vec2(q, 0.0) / R, 0.0).rgb - 0.72, 0.0) + max(textureLod(TEXTURE, u - vec2(q, 0.0) / R, 0.0).rgb - 0.72, 0.0) + max(textureLod(TEXTURE, u + vec2(0.0, q) / R, 0.0).rgb - 0.72, 0.0) + max(textureLod(TEXTURE, u - vec2(0.0, q) / R, 0.0).rgb - 0.72, 0.0)) * f; }
	c += s * vec3(0.6, 0.55, 0.8) * mix(1.0, 0.5, w);
	COLOR = vec4(world(c, UV), 1.0);
}
