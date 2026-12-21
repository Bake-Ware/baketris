shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// cut and stuck down: each edge throws a shadow on the sheet under it, the sheets have a tooth
	vec2 o = vec2(1.0) / R;
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	float l = lum(c);
	float sh_ = 0.0;
	for (int i = 1; i <= 4; i++) sh_ += clamp(lum(textureLod(TEXTURE, uv - o * vec2(1.3, 1.6) * float(i) * 1.6, 0.0).rgb) - l, -0.2, 0.2) * -0.0 + clamp(l - lum(textureLod(TEXTURE, uv - o * vec2(1.3, 1.6) * float(i) * 1.6, 0.0).rgb), 0.0, 0.35);
	float hi = clamp(l - lum(textureLod(TEXTURE, uv + o * vec2(-1.2, -1.4), 0.0).rgb), -0.3, 0.3);
	c *= 1.0 - clamp(sh_ * 0.55, 0.0, 0.42) * (1.0 - 0.7 * w);
	c += clamp(hi, 0.0, 0.3) * 0.35 * (1.0 - w);
	float fib = pn(px * vec2(0.06, 0.35)) * 0.5 + pn(px * vec2(0.5, 0.09)) * 0.5;
	float tooth = (ph(floor(px / 1.4)) - 0.5) * 0.05 + (fib - 0.5) * 0.10;
	c *= 1.0 + tooth * (1.0 - 0.5 * w);
	float sat = 1.12;
	c = mix(vec3(lum(c)), c, sat);
	vec2 e = min(uv, 1.0 - uv) * vec2(1.6, 1.0);
	float cut = min(e.x, e.y) - 0.020 - 0.012 * sin(uv.x * 40.0 + sin(uv.y * 23.0)) * 0.5 - 0.010 * pn(px / 24.0);
	c = mix(vec3(0.93, 0.87, 0.75) * (1.0 + tooth), c, smoothstep(-0.002, 0.002, cut));
	c *= 1.0 - 0.35 * smoothstep(0.016, 0.0, cut) * step(0.0, cut);
	// the stack near the top: the sheet has caught fire at its edges, and it eats its way in
	if (mood.x > 0.02) {
		float f = min(e.x, e.y) * 1.25 - mood.x * 0.20 - (pn(px / 60.0) - 0.5) * 0.16 - (pn(px / 17.0 + vec2(0.0, clock * 0.3)) - 0.5) * 0.045 + 0.02;
		float keep = 1.0 - w;
		c = mix(c, c * vec3(0.50, 0.30, 0.16), smoothstep(0.10, 0.0, f) * keep);
		c = mix(c, vec3(0.035, 0.020, 0.016) + vec3(0.9, 0.22, 0.03) * smoothstep(0.78, 0.92, pn(px / 6.0 + vec2(0.0, clock * 0.9))) * smoothstep(-0.10, -0.01, f) * 0.6, smoothstep(0.004, -0.004, f) * keep);
		float fl = pn(vec2(px.x / 16.0, px.y / 26.0 + clock * 4.0));
		c += vec3(1.0, 0.46, 0.10) * (exp(-abs(f) * 130.0) * 1.1 + exp(-abs(f - 0.02) * 32.0) * fl * 0.55) * keep * smoothstep(0.02, 0.2, mood.x);
	}
	c *= 1.0 + 0.03 * sin((uv.x + uv.y) * 5.0 + (clock * 0.4 + heat_t * 0.3));
	COLOR = vec4(world(c, UV), 1.0);
}
