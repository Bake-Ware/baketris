shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
// Sugar in the air: a soft pink bloom. All out the lights are off, the jars glow and syrup runs down the picture. Four lines and the whole shop is wound up like a lollipop, and lets go; its ropes stand in the picture as it turns.
uniform float wind = 0.0;               // 1..0 since a blast
uniform float drive = 0.0;
uniform float side_ = 1.0;
// how thick the syrup lies: a sheet along the top, and runs of it, each with a drop at its end; under 0 how near it is
float syrup(vec2 q) {
	float best = -1.0;
	float x = q.x * 9.0;
	for (int i = -1; i <= 1; i++) {
		float k = floor(x) + float(i), r = ph(vec2(k, 7.0)), r2 = ph(vec2(k, 23.0));
		float cx = (k + 0.5 + 0.34 * (r - 0.5)) / 9.0, wide = 0.030 + 0.022 * r2;
		float creep = fract(clock * (0.020 + 0.020 * r) + heat_t * 0.006 + r2);
		float len = drive * (0.13 + 0.42 * r2 * r2 + 0.20 * creep) + 0.012 * sin(clock * 1.7 + r * 30.0) * drive;
		float neck = mix(wide * 0.62, wide, smoothstep(len - 0.12, len - 0.01, q.y));
		vec2 d = vec2(q.x - cx - 0.004 * sin(q.y * 23.0 + r * 9.0), max(q.y - len, 0.0));
		best = max(best, 1.0 - length(d) / neck);
	}
	float sheet = 1.0 - q.y / max(drive * (0.075 + 0.030 * sin(q.x * 11.0 + 1.0) + 0.018 * sin(q.x * 23.0 + clock * 0.6)), 0.001);
	float s = clamp(0.5 + 0.5 * (best - sheet) / 0.5, 0.0, 1.0);               // they run into each other
	return min(mix(sheet, best, s) + 0.5 * s * (1.0 - s) * 0.5, 1.0) - (1.0 - drive) * 0.2;
}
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
	if (drive > 0.0 && w < 1.0) {                                        // all out: syrup runs down over everything, slow and thick
		vec2 q = vec2(uv.x * 1.6, uv.y);
		float h = syrup(q), e = 0.004;
		if (h > 0.0) {
			vec2 g = vec2(syrup(q + vec2(e, 0.0)) - h, syrup(q + vec2(0.0, e)) - h) / e;
			vec3 under = textureLod(TEXTURE, uv - clamp(g, vec2(-14.0), vec2(14.0)) * 0.0016, 0.0).rgb;
			float in_ = smoothstep(0.0, 0.10, h) * (1.0 - w);
			vec3 n = normalize(vec3(-g * 0.085, 1.0));
			vec3 sy = mix(vec3(0.62, 0.02, 0.20), vec3(1.0, 0.22, 0.46), clamp(0.40 + 0.65 * n.y * -1.0 + 0.30 * h, 0.0, 1.0));
			sy = mix(sy, under * vec3(1.25, 0.42, 0.62), 0.42);
			sy += vec3(1.0, 0.90, 0.94) * (smoothstep(0.945, 0.985, dot(n, normalize(vec3(-0.42, -0.50, 0.76)))) * 0.75 + 0.20 * pow(max(dot(n, normalize(vec3(0.55, 0.45, 0.7))), 0.0), 14.0));
			c = mix(c, sy, in_);
		} else c *= 1.0 - 0.35 * smoothstep(-0.35, 0.0, h) * (1.0 - w);           // its shadow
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
