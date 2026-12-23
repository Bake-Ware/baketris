shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// A basket and who lives in it. It comes out as the energy rises and dances to the beat, its hood opens when it gets dangerous; it looks at the
// piece. custom: from how much energy on it comes out (0..1), a seed, its colour, how big a cobra it is (0: a plain little one)
global uniform vec4 piece_at;
uniform float rise = 0.3;
uniform float boom_t = 99.0;
uniform float hood = 0.0;
varying flat vec4 cu;
varying flat vec2 look;
void vertex() {
	cu = INSTANCE_CUSTOM;
	vec2 d = piece_at.xy - MODEL_MATRIX[3].xy - vec2(0.0, 3.0);
	look = d / (length(d) + 4.0);
}
float mid(float y, float up) {                    // where its middle is at that height
	float t = clock * 1.5 + heat_t * 0.55;
	return (0.20 * sin(y * 2.1 - t + cu.y * 9.0) + 0.07 * sin(y * 4.0 + t * 1.3)) * smoothstep(-0.35, 0.5, y) * (0.8 + 0.12 * heat) + look.x * 0.22 * smoothstep(0.1, 1.4, y);
}
void fragment() {
	vec2 p = (UV - vec2(0.5, 1.0)) * vec2(2.4, -3.6) + vec2(0.0, -1.0);      // the basket's rim is at y 0; it can reach 2.6
	float px = fwidth(p.x) * 1.2;
	float on_ = smoothstep(cu.x, cu.x + 0.25, rise);
	float jump = boom_t < 2.2 ? smoothstep(0.0, 0.10, boom_t) * smoothstep(2.2, 0.7, boom_t) : 0.0;
	float top = -0.35 + (1.65 + 0.35 * cu.w) * max(on_, 0.8 * jump) + 0.40 * jump * cu.w + 0.05 * beat * heat * on_ + 0.04 * sin(clock * 2.0 + cu.y * 9.0);
	vec3 c = vec3(0.0); float a = 0.0;
	vec3 col = cu.z < 0.33 ? vec3(0.62, 0.36, 0.08) : (cu.z < 0.66 ? vec3(0.10, 0.42, 0.26) : vec3(0.62, 0.12, 0.10));
	// inside of the rim, behind it
	float rim = length(p * vec2(1.0, 3.2) - vec2(0.0, 0.0)) - 0.86;
	c = vec3(0.05, 0.022, 0.012); a = smoothstep(px, -px, rim);
	if (top > -0.3 && p.y < top + 0.35) {
		float m = mid(p.y, top);
		float x = p.x - m;
		float h = clamp((top - p.y) / 0.95, 0.0, 1.0);                           // down from its crown
		float open = cu.w * (0.45 + 0.55 * hood);
		float w = 0.155 + 0.05 * cu.w + 0.40 * open * pow(max(sin(3.1416 * pow(clamp(h * 1.05, 0.0, 1.0), 0.62)), 0.0), 1.6);
		float body = max(abs(x) - w, p.y - top + 0.10);
		if (p.y > -0.9) {
			float k = smoothstep(px, -px, body) * smoothstep(-0.95, -0.9, p.y);
			float q = clamp(x / w, -1.0, 1.0);
			vec3 b = col * (0.40 + 0.75 * sqrt(1.0 - q * q)) * (0.85 + 0.35 * smoothstep(0.6, -0.8, q));
			float s = fract(p.y * 9.0), be = smoothstep(0.62, 0.50, abs(x) / (0.155 + 0.05 * cu.w));
			b *= 0.80 + 0.35 * smoothstep(0.55, 0.2, length(vec2(fract(q * 5.0 + 0.5 * floor(p.y * 14.0)) - 0.5, fract(p.y * 14.0) - 0.5)));
			b = mix(b, vec3(0.92, 0.74, 0.42) * (0.60 + 0.45 * s) * (1.0 - 0.6 * smoothstep(0.14, 0.0, s)), be);     // the belly's bands
			if (cu.w > 0.5) {                                                        // the hood's marks: two eyes that are none
				vec2 e = vec2(abs(x) - w * 0.62, p.y - top + 0.46);
				float r = length(e * vec2(1.0, 0.75));
				b = mix(b, vec3(0.03, 0.015, 0.01), smoothstep(0.115 * open + px, 0.115 * open, r) * open);
				b = mix(b, vec3(0.98, 0.70, 0.20), smoothstep(px, 0.0, abs(r - 0.075 * open) - 0.016) * open);
			}
			b += vec3(1.0, 0.55, 0.2) * 0.25 * smoothstep(0.75, 1.0, abs(q)) * (0.5 + 0.5 * beat);
			c = mix(c, b, k); a = max(a, k);
		}
		vec2 h_ = p - vec2(mid(top, top), top) - look * 0.05;                      // the head
		float hs = 0.72 + 0.28 * cu.w;
		h_ /= hs;
		float hd = length(h_ * vec2(1.0, 1.30 - 0.35 * step(h_.y, 0.0))) - 0.235;
		float k = smoothstep(px, -px, hd);
		vec3 b = col * (0.65 + 0.8 * smoothstep(-0.2, 0.25, h_.y - h_.x * 0.5));
		b = mix(b, vec3(0.92, 0.74, 0.42) * 0.8, smoothstep(-0.05, -0.15, h_.y));
		float bite = jump * cu.w;
		float mo = max(abs(h_.x) - 0.13, abs(h_.y + 0.12 + 0.3 * h_.x * h_.x) - 0.010 - 0.055 * bite);
		b = mix(b, vec3(0.14, 0.01, 0.02), smoothstep(px, -px, mo));
		vec2 e = vec2(abs(h_.x) - 0.105, h_.y - 0.035);
		float bl = step(0.985, sin(clock * 0.7 + cu.y * 40.0));
		float er = length(e);
		vec3 ey = mix(vec3(1.0, 0.80, 0.15), vec3(1.0, 0.20, 0.06), hood);
		ey = mix(ey, vec3(0.02), smoothstep(px, 0.0, max(abs(e.x - look.x * 0.03 * sign(h_.x)) - 0.014, abs(e.y) - 0.045)));
		b = mix(b, vec3(0.03, 0.01, 0.01), smoothstep(0.072 + px, 0.072, er));
		b = mix(b, bl > 0.5 ? col : ey, smoothstep(0.056 + px, 0.056, er));
		c = mix(c, b, k); a = max(a, k);
		float f = fract(clock * 0.31 + cu.y * 3.0), out_ = smoothstep(0.0, 0.03, f) * smoothstep(0.20, 0.16, f);
		vec2 tg = h_ - vec2(0.02 * sin(clock * 40.0), -0.14);
		float ty = -tg.y / max(0.30 * out_, 0.01);
		float to = max(abs(abs(tg.x) - max(ty - 0.6, 0.0) * 0.12) - 0.012, max(ty - 1.0, -ty));
		float tk = smoothstep(px, -px, to) * step(0.05, out_);
		c = mix(c, vec3(0.80, 0.03, 0.08), tk); a = max(a, tk);
	}
	// the basket, over its foot
	float by = clamp(-p.y / 0.95, 0.0, 1.0);
	float bw = 0.86 + 0.13 * sin(by * 3.1416) - 0.10 * by;
	float front = 0.268 * sqrt(max(1.0 - pow(p.x / 0.86, 2.0), 0.0));
	float bd = max(abs(p.x) - bw, max(p.y + front, -p.y - 0.95 - front * 0.5));
	float k = smoothstep(px, -px, bd);
	vec2 q = vec2(asin(clamp(p.x / bw, -1.0, 1.0)) * 7.0, (p.y + front) * 11.0);
	vec2 qi = floor(q), qf = q - qi - 0.5;
	bool over = mod(qi.x + qi.y, 2.0) > 0.5;
	vec3 st = mix(vec3(0.58, 0.32, 0.10), vec3(0.74, 0.46, 0.17), ihash(qi)) * (0.50 + 0.65 * (1.0 - 3.2 * (over ? qf.y * qf.y : qf.x * qf.x)));
	if (abs(p.y + front + 0.46) < 0.16) st = mix(st, col * 1.1 * (0.5 + 0.6 * (1.0 - 3.2 * qf.y * qf.y)), 0.8);
	st *= 0.35 + 0.75 * sqrt(max(1.0 - pow(p.x / bw, 2.0), 0.0)) * (1.0 - 0.25 * p.x);
	float lip = abs(p.y + front) - 0.055;
	st = mix(st, vec3(0.80, 0.52, 0.20) * (0.6 + 0.5 * step(0.5, fract(q.x * 0.8 + q.y * 0.3))), smoothstep(px, -px, lip));
	k = max(k, smoothstep(px, -px, max(lip, abs(p.x) - 0.90)));
	c = mix(c, st, k); a = max(a, k);
	ALBEDO = shown(c); ALPHA = a;
}
