shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
uniform float drive = 0.0;
uniform float boom_ = 9.0;
// Water over the eyes after a blast; in OVERDRIVE the light outside comes in, in nets of it that wander over everything.
void fragment() {
	vec2 uv = UV;
	float asp = TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x;
	float w = 1.0 - in_play(uv, 0.015);
	vec2 at = uv;
	vec2 p = uv * vec2(asp, 1.0);
	float wet = 0.0;
	if (boom_ < 3.4 && w > 0.01) {
		float k = smoothstep(0.08, 0.35, boom_) * smoothstep(3.4, 1.4, boom_);
		vec2 q = vec2(p.x * 7.0, p.y * 1.6 - boom_ * 1.1);
		float a = pn(q), b = pn(q + vec2(0.35, 0.0)), a2 = pn(q * 2.3 + 9.0), b2 = pn((q + vec2(0.35, 0.0)) * 2.3 + 9.0);
		wet = k * w;
		vec2 o = vec2((a - b) * 0.060 + (a2 - b2) * 0.022, (a - 0.5) * 0.020) * wet;
		if (in_play(uv + o, 0.02) < 0.5) at = uv + o;
		wet *= smoothstep(0.10, 0.30, abs(a - b)) * 0.5;
	}
	vec3 c = textureLod(TEXTURE, at, 0.0).rgb;
	c += vec3(0.25, 0.45, 0.50) * wet * 0.5;
	if (drive > 0.01 && w > 0.01) {
		vec2 q = p * 4.0;
		float n = pn(q + vec2(clock * 0.5, clock * 0.3)) + pn(q * 1.35 - vec2(clock * 0.45, 7.0)) - 1.0;
		float net = pow(max(1.0 - abs(n) * 4.0, 0.0), 3.0);
		vec3 h = 0.5 + 0.5 * cos(6.2832 * (clock * 0.10 + p.x * 0.5 + p.y * 0.3 + vec3(0.0, 0.33, 0.67)));
		c += h * net * drive * w * (0.16 + 0.14 * beat) + h * drive * w * 0.03;
	}
	COLOR = vec4(world(c, UV), 1.0);
}
