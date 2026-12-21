shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// light running over in the glass: a ring of it round what is bright
	vec2 o = vec2(1.0) / vec2(1280.0, 800.0);
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	vec3 h = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float an = float(i) * 0.7854 + 0.3;
		float r = i % 2 == 0 ? 9.0 : 20.0;
		vec3 s = textureLod(TEXTURE, uv + vec2(cos(an), sin(an)) * r * o, 0.0).rgb;
		h += max(s - 0.42, 0.0) * (i % 2 == 0 ? 1.0 : 0.7);
	}
	c += h * vec3(0.16, 0.075, 0.03) * (1.0 + 0.2 * heat);
	// and a faint second picture, from the glass's other side
	vec3 gh = textureLod(TEXTURE, uv * vec2(0.985, 0.985) + vec2(0.012, 0.005), 0.0).rgb;
	c += max(gh - 0.5, 0.0) * vec3(0.10, 0.05, 0.03);
	c = mix(c, c * vec3(1.06, 0.96, 0.84), 0.6);
	c += (ph(px + floor(clock * 24.0) * 17.0) - 0.5) * 0.018;
	COLOR = vec4(world(c, UV), 1.0);
}
