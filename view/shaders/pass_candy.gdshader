shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
// Sugar in the air: a soft pink bloom. Four lines and the whole shop is wound up like a lollipop, and lets go; its ropes stand in the picture as it turns.
uniform float wind = 0.0;               // 1..0 since a blast
uniform float drive = 0.0;
uniform float side_ = 1.0;
void fragment() {
	vec2 uv = UV;
	float w = in_play(uv, 0.02);
	float k = 0.0;
	vec2 d = (uv - vec2(0.5, 0.55)) * vec2(1.6, 1.0);
	float r = length(d);
	if (wind > 0.0) {
		float t = 1.0 - wind;
		k = smoothstep(0.0, 0.16, t) * smoothstep(1.0, 0.22, t);
		float a = side_ * k * 1.25 * exp(-r * 0.9) * (1.0 + 0.10 * sin(t * 40.0) * (1.0 - t));
		vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d;
		uv = mix(uv, q * vec2(0.625, 1.0) + vec2(0.5, 0.55), 1.0 - w);
		uv = 1.0 - abs(1.0 - abs(uv));
		uv = mix(uv, UV, step(0.01, in_play(uv, 0.03)));                     // (the well and its plates are not wound up with it)
	}
	vec3 c = textureLod(TEXTURE, uv, 0.0).rgb;
	if (w < 1.0) {
		vec3 hi = vec3(0.0), av = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.7854 + 0.3;
			vec3 s = textureLod(TEXTURE, uv + vec2(cos(a) * 0.625, sin(a)) * (i % 2 == 0 ? 0.010 : 0.0042), 0.0).rgb;
			hi += max(s - 0.62, 0.0);
			av += s;
		}
		c = mix(c, av * 0.125, 0.22 * (1.0 - w));
		c += hi * 0.075 * vec3(1.0, 0.62, 0.78) * (1.0 - w);
		float l = lum(c);
		c = mix(c, mix(vec3(l), c, 1.10), 1.0 - w);
	}
	if (drive > 0.0 && w < 1.0) {                                        // all out: the wheel's light goes round the whole shop
		float s = atan(d.y, d.x) / 6.2832 * 10.0 + r * 0.8 - clock * 0.35 - heat_t * 0.25;
		float f = abs(fract(s) - 0.5) * 2.0;
		vec3 ray = mix(vec3(1.0, 0.16, 0.50), vec3(1.0, 0.80, 0.22), step(1.0, mod(floor(s), 2.0)));
		c = 1.0 - (1.0 - c) * (1.0 - ray * smoothstep(0.35, 0.65, f) * smoothstep(0.30, 0.85, r) * (0.20 + 0.22 * beat) * drive * (1.0 - w));
	}
	if (k > 0.0) {
		float t = 1.0 - wind;
		float s = atan(d.y, d.x) / 6.2832 * 4.0 * side_ + r * 4.6 - t * 3.2;
		float f = fract(s), id = mod(floor(s), 2.0);
		float rope = sqrt(max(1.0 - pow(f * 2.0 - 1.0, 2.0), 0.0));
		vec3 pc = mix(vec3(0.98, 0.20, 0.42), vec3(1.0, 0.92, 0.90), id) * (0.45 + 0.6 * rope);
		pc += vec3(1.0) * smoothstep(0.10, 0.0, abs(f - 0.34)) * 0.18;
		float reach = smoothstep(0.0, 0.20, t) * 1.25;
		float m = smoothstep(reach, reach - 0.10, r) * smoothstep(0.95, 0.35, t) * 0.78;
		c = mix(c, pc, m * (1.0 - w));
	}
	COLOR = vec4(world(c, UV), 1.0);
}
