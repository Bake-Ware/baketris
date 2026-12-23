shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
uniform int what = 0;             // 0 the carpet, 1 a side wall, 2 the ceiling, 3 the far wall
uniform float drive = 0.0;
uniform float boom_ = 99.0;
uniform float land = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
float sg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }
void fragment() {
	vec3 c = vec3(0.0);
	float on_ = 1.0 - 0.8 * smoothstep(0.02, 0.1, boom_) * smoothstep(1.3, 0.9, boom_ + 0.3 * step(0.5, fract(clock * 11.0)));
	vec3 pink = mix(vec3(1.0, 0.10, 0.52), hue(clock * 0.25), drive), cyan = mix(vec3(0.05, 0.62, 1.0), hue(clock * 0.25 + 0.4), drive);
	float far = smoothstep(-10.0, -46.0, wp.z);
	if (what == 0) {
		// a carpet from another decade: worms, rings and splinters that shine under the black light
		vec2 p = wp.xz * 0.42;
		vec2 i = floor(p), f = p - i - 0.5;
		float h = ihash(i), an = h * 40.0;
		f -= 0.22 * (vec2(fract(h * 17.0), fract(h * 29.0)) - 0.5);
		vec2 r = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * f;
		float k = fract(h * 7.0), d;
		if (k < 0.30) d = abs(r.y - 0.09 * sin(r.x * 17.0)) - 0.035 + step(0.33, abs(r.x));
		else if (k < 0.55) d = abs(length(r) - 0.20) - 0.045;
		else if (k < 0.80) d = max(abs(r.x) * 1.7 + r.y - 0.24, -r.y - 0.20);
		else d = abs(r.x * 0.6 + (r.y > 0.0 ? 0.10 : -0.10) - r.y * 0.4) - 0.05 + step(0.30, abs(r.y));
		float px = fwidth(p.x) + fwidth(p.y);
		c = vec3(0.022, 0.010, 0.048) * (0.8 + 0.4 * vnoise(p * 23.0));
		vec3 k2 = h < 0.3 ? vec3(1.0, 0.16, 0.50) : h < 0.55 ? vec3(0.10, 0.80, 0.85) : h < 0.8 ? vec3(1.0, 0.72, 0.10) : vec3(0.45, 0.95, 0.20);
		c = mix(c, k2 * (0.20 + 0.10 * heat * 0.5 + 0.10 * beat), smoothstep(px, -px, d) * (1.0 - far));
		// the machines' light lies on it
		float row = exp(-pow(abs(abs(wp.x) - 12.5) * 0.22, 2.0));
		float cell = wp.z / 4.9, ci = floor(cell);
		vec3 sc = hue(ihash(vec2(ci, sign(wp.x) + 3.0)));
		float fl = 0.75 + 0.25 * sin(clock * 3.0 + ci * 2.0) * sin(clock * 7.3 + ci);
		c += (sc * 0.7 + 0.2) * row * exp(-pow(abs(fract(cell) - 0.5) * 2.4, 2.0)) * 0.30 * fl * on_;
		c += (pink * 0.5 + cyan * 0.5) * 0.030 * on_ * (1.0 + heat * 0.5);
		float w = pow(0.5001 + 0.5 * sin(length(wp.xz) * 0.7 - (clock * 5.0 + heat_t)), 8.0);                                          // OVERDRIVE: rings run out over it
		c += k2 * smoothstep(px, -px, d - 0.02) * w * drive * 0.9 + hue(length(wp.xz) * 0.03 - clock * 0.3) * w * drive * 0.10;
	} else if (what == 1) {
		// panelling, two tubes of light along the whole of it, pictures in frames
		float u = wp.z, y = wp.y;
		float pn = abs(fract(u / 2.45) - 0.5);
		c = vec3(0.022, 0.008, 0.038) * (0.7 + 0.5 * vnoise(vec2(u * 0.6, y * 9.0)));
		c *= 1.0 - 0.6 * smoothstep(0.47, 0.49, pn);
		float t1 = abs(y - 18.0 - 0.0), t2 = abs(y - 10.4 - 1.1 * abs(fract(u / 9.8) * 2.0 - 1.0));
		c += pink * (smoothstep(0.13, 0.08, t1) * 1.15 + exp(-t1 * 0.75) * 0.30 + exp(-t1 * 3.0) * 0.30) * on_ * (0.85 + 0.25 * beat);
		c += cyan * (smoothstep(0.12, 0.07, t2) * 1.10 + exp(-t2 * 0.9) * 0.24 + exp(-t2 * 3.4) * 0.28) * on_ * (0.85 + 0.12 * heat);
		c += vec3(1.0) * (smoothstep(0.06, 0.02, t1) + smoothstep(0.05, 0.02, t2)) * 0.45 * on_;
		vec2 p = vec2(fract(u / 7.35) - 0.5, (y - 14.4) / 7.35);
		float id = floor(u / 7.35);
		float fr = max(abs(p.x) - 0.24, abs(p.y) - 0.30);
		if (fr < 0.0) {                                       // a poster: a sun, hills, a thing that flies
			float h = ihash(vec2(id, 3.0));
			vec3 a = hue(h), b = hue(h + 0.4);
			c = mix(a * 0.5, b * 0.16, smoothstep(-0.2, 0.3, p.y));
			c = mix(c, vec3(1.0, 0.85, 0.45) * 0.75, step(length(p - vec2(0.05, 0.05)), 0.12) * step(0.25, fract(p.y * 24.0)));
			c = mix(c, b * 0.12, step(p.y, -0.10 + 0.06 * sin(p.x * 14.0 + h * 9.0) + 0.03 * sin(p.x * 41.0)));
			c = mix(c, vec3(0.9), step(abs(p.x + 0.10 - p.y * 0.4) * 3.0 + abs(p.y - 0.13), 0.05));
			c *= 0.75 + 0.35 * beat * heat * 0.3;
		}
		c = mix(c, vec3(0.32, 0.22, 0.10), step(abs(fr - 0.008), 0.010));
		float cg = exp(-max(y - 8.0, 0.0) * 0.35) * exp(-max(8.0 - y, 0.0) * 0.15);                                                  // what the machines throw up it
		c += hue(ihash(vec2(floor(wp.z / 4.9), sign(wp.x) + 3.0))) * cg * 0.10 * on_;
	} else if (what == 2) {
		vec2 p = wp.xz * 0.9, i = floor(p);
		float h = ihash(i);
		c = vec3(0.012, 0.006, 0.030);
		c += mix(vec3(0.6, 0.8, 1.0), vec3(1.0, 0.7, 0.9), h) * smoothstep(0.09, 0.02, length(p - i - 0.5 - 0.6 * (vec2(fract(h * 13.0), fract(h * 31.0)) - 0.5))) * step(0.45, h) * (0.35 + 0.65 * pow(0.5001 + 0.5 * sin(clock * 1.5 + h * 60.0), 3.0));
		float zz = abs(abs(wp.x) - 11.0 - 2.2 * abs(fract(wp.z / 9.8) * 2.0 - 1.0));
		float ch = 0.55 + 0.45 * step(0.4, fract(wp.z * 0.06 + clock * 0.5 + heat_t * 0.35));
		vec3 k = mix(vec3(1.0, 0.70, 0.12), hue(wp.z * 0.02 + clock * 0.3), drive);
		c += k * (smoothstep(0.14, 0.09, zz) * 1.2 + exp(-zz * 1.1) * 0.28) * on_ * ch;
	} else {
		// far back: a great sun of tubes
		vec2 p = (wp.xy - vec2(0.0, 10.0));
		float r = length(p), a = atan(p.y, p.x) / 6.2832;
		c = vec3(0.045, 0.012, 0.075) * (0.6 + 0.4 * vnoise(wp.xy * vec2(0.7, 6.0)));
		float rg = floor(r / 2.4), d = abs(r - (rg + 0.5) * 2.4);
		float sp = step(0.10, abs(fract(a * 20.0 + rg * 0.5) - 0.5));
		vec3 k = hue(0.92 - rg * 0.07 + 0.3 * drive * clock);
		float fl = 0.45 + 0.55 * step(0.5, fract(rg * 0.25 - clock * 0.8 - heat_t * 0.4));
		c += k * (smoothstep(0.16, 0.08, d) * 1.2 + exp(-d * 1.8) * 0.35) * sp * fl * on_ * step(r, 17.0) * step(3.0, r);
		c += vec3(1.0, 0.5, 0.2) * exp(-r * 0.10) * 0.10;
	}
	if (what < 3) c = mix(c, vec3(0.07, 0.015, 0.11), far * 0.5);
	ALBEDO = shown(c);
}
