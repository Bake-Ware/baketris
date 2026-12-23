shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// kind 0: a mole in its hole, that comes out to see what the noise was; 1: a beetle that walks; 2: roots people eat, in the ground (a carrot, a radish, a potato)
global uniform vec4 piece_at;
uniform int kind = 0;
uniform float up = 0.0;
uniform float seed_ = 0.0;
uniform float walk = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float px = fwidth(p.x) * 1.2;
	vec3 c = vec3(0.0); float a = 0.0;
	if (kind == 0) {
		float hole = length((p - vec2(0.0, -0.10)) * vec2(1.0, 1.05)) - 0.80 - 0.05 * vnoise(p * 5.0);
		a = smoothstep(px, -px, hole);
		c = vec3(0.022, 0.011, 0.007) + vec3(0.20, 0.10, 0.05) * smoothstep(0.10, 0.0, -hole) * smoothstep(0.4, -0.8, p.y);
		vec2 q = p - vec2(0.05 * sin(clock * 1.1), -1.45 + 1.12 * up + 0.02 * sin(clock * 5.0));
		float hd = length(q * vec2(1.0, 0.88)) - 0.58;
		float bod = max(abs(q.x) - 0.66, q.y + 0.05);
		float d = min(hd, bod);
		float k = smoothstep(px, -px, d) * a;
		float fur = 0.75 + 0.5 * vnoise(q * vec2(26.0, 9.0));
		vec3 m = vec3(0.135, 0.105, 0.115) * (0.55 + 0.9 * smoothstep(-0.6, 0.6, q.y - q.x * 0.4)) * fur;
		// snout
		float sn = length((q - vec2(0.0, -0.10)) * vec2(1.0, 1.25)) - 0.27;
		m = mix(m, vec3(0.62, 0.36, 0.32) * (0.7 + 0.5 * smoothstep(-0.3, 0.2, q.y)), smoothstep(px, -px, sn));
		m = mix(m, vec3(0.95, 0.42, 0.44) + 0.25 * smoothstep(0.05, 0.0, length(q - vec2(-0.03, 0.07))), smoothstep(px, -px, length((q - vec2(0.0, 0.03)) * vec2(1.0, 1.3)) - 0.10));
		m = mix(m, vec3(0.05), smoothstep(px, -px, max(abs(q.y + 0.20 - 0.8 * q.x * q.x) - 0.012, abs(q.x) - 0.11)));
		m = mix(m, vec3(0.92, 0.90, 0.80), smoothstep(px, -px, max(abs(q.x) - 0.045, abs(q.y + 0.235) - 0.035)));
		vec2 e = vec2(abs(q.x) - 0.24, q.y - 0.20);
		m = mix(m, vec3(0.015), smoothstep(px, -px, length(e) - 0.055)); m = mix(m, vec3(1.0), smoothstep(px, -px, length(e - vec2(-0.015, 0.02)) - 0.016));
		// a miner's lamp on a strap
		float hb = max(abs(q.y - 0.42 + 0.35 * q.x * q.x) - 0.06, hd);
		m = mix(m, vec3(0.70, 0.12, 0.06), smoothstep(px, -px, hb));
		float la = length(q - vec2(0.0, 0.42)) - 0.13;
		m = mix(m, vec3(0.45, 0.40, 0.30), smoothstep(px, -px, la)); m = mix(m, vec3(1.0, 0.90, 0.55) * 1.2, smoothstep(px, -px, la + 0.035));
		c = mix(c, m, k);
		c += vec3(1.0, 0.75, 0.35) * exp(-length(q - vec2(0.0, 0.42)) * 4.5) * 0.45 * up * a;
		// nobody out: two eyes in the dark, that blink
		vec2 ge = vec2(abs(p.x - 0.04 * sin(clock * 0.7)) - 0.17, p.y + 0.12);
		c += vec3(0.95, 0.75, 0.40) * smoothstep(px, -px, length(ge) - 0.055) * (1.0 - smoothstep(0.02, 0.25, up)) * step(0.05, fract(clock * 0.23)) * a;
		// two broad hands on the edge
		vec2 h_ = vec2(abs(p.x) - 0.50, p.y + 0.66 - 0.22 * up);
		float pa = length(h_ * vec2(1.0, 1.2)) - 0.17; pa = min(pa, max(abs(h_.y - 0.15) - 0.10, abs(abs(h_.x) - 0.075) - 0.035 + 0.0)); pa = min(pa, max(abs(h_.y - 0.15) - 0.12, abs(h_.x) - 0.03));
		float hk = smoothstep(px, -px, pa) * smoothstep(0.15, 0.4, up);
		c = mix(c, vec3(0.86, 0.46, 0.42) * (0.7 + 0.5 * smoothstep(-0.2, 0.2, h_.y)), hk); a = max(a, hk);
	} else if (kind == 1) {
		vec2 q = p; float w = walk * 6.0;
		float d = 9.0;
		for (int i = 0; i < 3; i++) {                               // legs
			float f = float(i), s = sin(w + f * 2.1);
			vec2 h_ = vec2(-0.34 + 0.32 * f, -0.18), fo = h_ + vec2(0.14 * s + 0.06 * (f - 1.0), -0.34 + 0.08 * max(cos(w + f * 2.1), 0.0));
			vec2 ab = fo - h_, pa = q - h_;
			d = min(d, length(pa - ab * clamp(dot(pa, ab) / dot(ab, ab), 0.0, 1.0)) - 0.030);
		}
		a = smoothstep(px, -px, d); c = vec3(0.03, 0.02, 0.03);
		float bo = length((q - vec2(-0.10, 0.02)) * vec2(1.0, 1.55)) - 0.50, hd = length(q - vec2(0.50, -0.05)) - 0.19;
		vec3 sh = mix(vec3(0.02, 0.12, 0.10), vec3(0.10, 0.42, 0.22), smoothstep(-0.4, 0.4, q.y - q.x * 0.3)) + vec3(0.30, 0.12, 0.42) * smoothstep(0.2, -0.3, q.y) * 0.5;
		sh += vec3(0.8, 1.0, 0.9) * smoothstep(0.08, 0.0, length((q - vec2(-0.20, 0.20)) * vec2(0.45, 1.0)) - 0.02) * 0.7;
		sh *= 1.0 - 0.6 * smoothstep(0.02 + px, 0.0, abs(q.x - 0.22 + 0.2 * q.y));
		c = mix(c, vec3(0.05, 0.03, 0.05) + 0.12 * smoothstep(0.0, 0.2, q.y), smoothstep(px, -px, hd)); a = max(a, smoothstep(px, -px, hd));
		c = mix(c, sh, smoothstep(px, -px, bo)); a = max(a, smoothstep(px, -px, bo));
		c = mix(c, vec3(1.0), smoothstep(px, -px, length(q - vec2(0.56, 0.02)) - 0.065)); c = mix(c, vec3(0.0), smoothstep(px, -px, length(q - vec2(0.585, 0.02)) - 0.03));
		float an = abs(length(q - vec2(0.62, 0.32)) - 0.20 - 0.02 * sin(clock * 6.0)) - 0.016; an = max(an, max(-(q.x - 0.52), 0.12 - q.y));
		c = mix(c, vec3(0.05, 0.03, 0.05), smoothstep(px, -px, an)); a = max(a, smoothstep(px, -px, an));
	} else {
		float y = clamp((0.62 - p.y) / 1.5, 0.0, 1.0);
		bool ra = seed_ > 0.5;
		float w = ra ? 0.36 * sqrt(max(1.0 - pow((p.y - 0.26) / 0.38, 2.0), 0.0)) + 0.03 * step(p.y, 0.0) * (1.0 - y) : 0.34 * pow(1.0 - y, 0.75) * smoothstep(0.66, 0.50, p.y);
		float x = p.x - 0.05 * sin(p.y * 4.0) * y;
		float d = abs(x) - w;
		a = smoothstep(px, -px, d) * step(p.y, 0.64) * step(0.001, 1.0 - y);
		vec3 b = ra ? mix(vec3(0.85, 0.08, 0.20), vec3(0.95, 0.85, 0.82), smoothstep(0.05, -0.12, p.y)) : vec3(1.0, 0.36, 0.04);
		c = b * (0.45 + 0.65 * sqrt(max(1.0 - pow(x / max(w, 0.01), 2.0), 0.0)) - 0.2 * x) * (ra ? 1.0 : 0.85 + 0.2 * smoothstep(0.1, 0.3, abs(fract(p.y * 7.0 + 0.4 * sin(x * 9.0)) - 0.5)));
		for (int i = 0; i < 5; i++) {
			float f = float(i) - 2.0; vec2 q = p - vec2(0.0, 0.58); float yy = clamp(q.y / 0.42, 0.0, 1.0);
			float l = abs(q.x - f * 0.16 * yy * yy - 0.03 * sin(clock * 1.5 + f) * yy) - (0.035 + 0.05 * sin(yy * 3.1416));
			float k = smoothstep(px, -px, l) * step(0.0, q.y) * step(q.y, 0.42);
			c = mix(c, mix(vec3(0.05, 0.22, 0.03), vec3(0.25, 0.55, 0.08), yy), k); a = max(a, k);
		}
	}
	ALBEDO = shown(c); ALPHA = a;
}
