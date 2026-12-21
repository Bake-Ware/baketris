shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// glass: what is off to the side is frosted, the edges of the screen are round, a ripple on the beat
	float w = in_play(uv, 0.02);
	vec2 d = (uv - 0.5) * vec2(1.6, 1.0);
	float r = length(d);
	float rp = r - fract(clock * 0.5) * 1.2;
	vec2 o2 = d / (r + 0.001) * sin(rp * 60.0) * exp(-abs(rp) * 14.0) * 0.0022 * (1.0 - w) * (0.4 + heat * 0.5);
	vec2 u = uv + o2;
	c = textureLod(TEXTURE, u, 0.0).rgb;
	vec2 hp = vec2(0.255, 0.53);
	float panel = (1.0 - smoothstep(0.085, 0.095, abs(uv.x - hp.x))) * step(0.265, uv.y) * (1.0 - step(0.78, uv.y)) * (1.0 - w);
	if (panel > 0.01) {
		vec3 s = vec3(0.0);
		for (int i = 0; i < 12; i++) { float a = float(i) * 2.4, k = sqrt(float(i) + 0.5) * 4.6; s += textureLod(TEXTURE, u + vec2(cos(a), sin(a)) * k / vec2(1280.0, 800.0), 0.0).rgb; }
		c = mix(c, mix(s / 12.0, vec3(0.30, 0.30, 0.46), 0.42), panel);
	}
	vec2 e = min(px, vec2(1280.0, 800.0) - px);
	vec2 cr = max(34.0 - e, 0.0);
	float round_ = smoothstep(33.0, 35.0, length(cr));
	float rim = smoothstep(3.0, 1.0, min(e.x, e.y)) + smoothstep(31.0, 33.0, length(cr)) * (1.0 - round_);
	c = mix(c, vec3(0.06, 0.06, 0.09), max(round_, 0.0));
	c = mix(c, vec3(0.10, 0.10, 0.14), clamp(rim, 0.0, 1.0) * 0.8);
	c += 0.05 * smoothstep(0.02, 0.0, abs(fract((uv.x + uv.y * 0.5) * 0.8 - clock * 0.04) - 0.5) - 0.05) * (1.0 - w) * 0.6;
	COLOR = vec4(world(c, UV), 1.0);
}
