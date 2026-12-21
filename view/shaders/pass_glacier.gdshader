shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// through a wall of ice: facets at the rim, each bending what is behind it into colours
	vec2 p = uv * vec2(11.2, 7.0);
	vec2 i2 = floor(p), f = fract(p);
	float a1 = 9.0, a2 = 9.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); float d = length(g + 0.15 + 0.7 * vec2(ph(i2 + g), ph(i2 + g + 31.0)) - f); if (d < a1) { a2 = a1; a1 = d; id = i2 + g; } else if (d < a2) a2 = d; }
	vec2 e = min(uv, 1.0 - uv) * vec2(1.6, 1.0);
	float k = smoothstep(0.27, 0.05, min(e.x, e.y) + 0.10 * (ph(id + 3.0) - 0.5)) * (1.0 - w);
	vec2 tl = (vec2(ph(id + 5.0), ph(id + 8.0)) - 0.5) * 0.050 * k;
	float sh_ = 0.5 + 0.5 * sin(clock * 0.7 + ph(id) * 6.28 + heat);
	c = vec3(textureLod(TEXTURE, uv + tl * 1.25, 0.0).r, textureLod(TEXTURE, uv + tl, 0.0).g, textureLod(TEXTURE, uv + tl * 0.75, 0.0).b);
	c = mix(c, c * vec3(0.80, 0.97, 1.10) + vec3(0.04, 0.08, 0.11), k * 0.8);
	vec3 irid = 0.5 + 0.5 * cos(6.2832 * (ph(id + 2.0) + sh_ * 0.3 + vec3(0.0, 0.33, 0.67)));
	c += irid * k * 0.10 * (0.4 + sh_) * (1.0 + 0.4 * heat);
	c += vec3(0.8, 0.95, 1.0) * smoothstep(0.05, 0.0, a2 - a1) * k * 0.40;
	vec3 s = vec3(0.0);
	for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854; s += max(textureLod(TEXTURE, uv + vec2(cos(a), sin(a)) * (i % 2 == 0 ? 8.0 : 17.0) / R, 0.0).rgb - 0.75, 0.0); }
	c += s * 0.07;
	COLOR = vec4(world(c, UV), 1.0);
}
