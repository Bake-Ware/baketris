shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// through a maker's glass: it ticks, the rim is cut with teeth, brass in the light
	float beat_ = floor((clock * 2.0 + heat_t)) + smoothstep(0.80, 1.0, fract((clock * 2.0 + heat_t)));
	vec2 d = (uv - 0.5) * vec2(1.6, 1.0);
	float r = length(d), an = atan(d.y, d.x);
	float tk = sin(min(fract((clock * 2.0 + heat_t)) * 14.0, 3.1416)) * 0.0035 * (1.0 - w);
	vec2 e = mat2(vec2(cos(tk), sin(tk)), vec2(-sin(tk), cos(tk))) * d;
	float bul = 1.0 - 0.035 * smoothstep(0.35, 0.9, r) * (1.0 - w);
	c = textureLod(TEXTURE, mix(e * bul / vec2(1.6, 1.0) + 0.5, uv, w), 0.0).rgb;
	float l = lum(c);
	vec3 br = mix(vec3(0.06, 0.025, 0.01), mix(vec3(0.72, 0.42, 0.14), vec3(1.0, 0.93, 0.72), smoothstep(0.4, 1.0, l)), smoothstep(0.0, 0.6, l));
	c = mix(c, br, 0.38 * (1.0 - 0.92 * w));
	float a2 = an + beat_ * 0.1047 * 0.5;
	float tooth = smoothstep(-0.25, 0.25, sin(a2 * 48.0)) * 0.022;
	float rim = r - 0.905 + tooth;
	c = mix(c, vec3(0.11, 0.06, 0.02) * (0.7 + 0.5 * sin(an * 2.0 + 1.0)), smoothstep(-0.003, 0.003, rim));
	c += vec3(1.0, 0.78, 0.40) * exp(-abs(rim) * 160.0) * (0.35 + 0.15 * sin(an * 3.0 + clock));
	float tick = smoothstep(0.004, 0.001, abs(fract(an * 9.5493) - 0.5) * r * 0.1) * step(0.845, r) * step(r, 0.870);
	c = mix(c, vec3(0.95, 0.76, 0.40), tick * 0.55 * (1.0 - w));
	vec3 s = vec3(0.0);
	if (w < 0.98) for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854; s += max(textureLod(TEXTURE, uv + vec2(cos(a), sin(a)) * (i % 2 == 0 ? 6.0 : 13.0) / R, 0.0).rgb - 0.6, 0.0); }
	c += s * vec3(0.09, 0.065, 0.03);
	COLOR = vec4(world(c, UV), 1.0);
}
