shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	vec2 res = vec2(320.0, 200.0);
	vec2 u = uv * res;
	vec2 id = floor(u), f = fract(u);
	vec2 sz = 1.0 / res;
	float v = lum(cell(TEXTURE, (id + 0.5) * sz, sz));
	float v2 = lum(textureLod(TEXTURE, (id + vec2(-0.9, -0.9) + 0.5) * sz, 0.0).rgb);      // what lies up and left: its shadow on the back glass
	float s = floor(clamp(v, 0.0, 0.999) * 4.0) / 3.0;
	float s2 = floor(clamp(v2, 0.0, 0.999) * 4.0) / 3.0;
	vec3 back = vec3(0.60, 0.66, 0.30);
	vec3 ink = vec3(0.075, 0.16, 0.085);
	back *= 0.96 + 0.06 * pn(uv * vec2(6.0, 4.0)) - 0.10 * dot(uv - 0.5, uv - 0.5);
	back *= 1.0 - 0.13 * (1.0 - s2);
	back *= 1.0 + 0.05 * beat * heat * 0.5;
	vec2 e = abs(f - 0.5);
	float dot_ = smoothstep(0.5, 0.40, max(e.x, e.y));   // a dot, and the line round it
	c = mix(back, mix(back, ink, 0.96 - 0.96 * s), dot_ * 0.88 + 0.12);
	c = mix(c, c * 0.965, 1.0 - dot_);
	COLOR = vec4(world(c, UV), 1.0);
}
