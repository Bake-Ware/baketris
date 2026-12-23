shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// The shop's back wall: striped paper with a sprig in every other stripe, panelling below, an awning along the top with bulbs on its hem.
// All out, the stripes turn into a wheel of rock and run.
uniform float drive = 0.0;
uniform float boom = 0.0;
uniform float run = 0.0;                // how far the wheel has turned
void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	float px = fwidth(q.y);
	vec3 c;
	// paper
	float sx = q.x / 0.17, si = floor(sx), sf = fract(sx) - 0.5;
	float odd = mod(si, 2.0);
	vec3 rose = vec3(0.36, 0.045, 0.125), cream = vec3(0.52, 0.29, 0.25);
	c = mix(rose, cream, odd);
	float line = smoothstep(0.035, 0.010, abs(abs(sf) - 0.42));
	c = mix(c, odd > 0.5 ? vec3(0.42, 0.10, 0.16) : vec3(0.55, 0.22, 0.26), line * 0.7);
	vec2 g = vec2(sf * 0.17, (fract(q.y / 0.21 + 0.5 * mod(si, 4.0) * 0.5) - 0.5) * 0.21);       // a sweet in its wrapper, over and over
	float an = 0.6;
	vec2 r = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * g;
	float sw = min(length(r) - 0.022, max(abs(abs(r.x) - 0.036) - 0.014, abs(r.y) - 0.004 - 0.9 * max(abs(r.x) - 0.022, 0.0)));
	c = mix(c, odd > 0.5 ? vec3(0.40, 0.09, 0.17) : vec3(0.60, 0.26, 0.28), smoothstep(px, -px, sw) * 0.75);
	// the wheel
	if (drive > 0.0) {
		vec2 w = q - vec2(0.0, 0.05);
		float a = atan(w.y, w.x) / 6.2832 * 14.0 + length(w) * 1.1 - run;
		float f = fract(a), h = floor(a);
		float e = fwidth(length(w)) * 3.0 + 0.02;
		float s = smoothstep(0.0, e, f) * smoothstep(1.0, 1.0 - e, f);
		vec3 a1 = vec3(0.62, 0.020, 0.16), a2 = mod(h, 4.0) < 2.0 ? vec3(0.70, 0.30, 0.055) : vec3(0.030, 0.30, 0.40);
		vec3 k = mod(h, 2.0) < 1.0 ? a1 : a2;
		k *= (0.55 + 0.45 * s) * (0.50 + 0.28 * beat + 0.25 * length(w));
		c = mix(c, k, drive * 0.88);
	}
	// lamplight, from above on either side
	float lamp = exp(-pow((abs(q.x) - 1.40) * 1.7, 2.0)) * smoothstep(-1.0, 0.9, q.y);
	c *= 0.42 + 1.05 * lamp;
	// panelling
	float rail = -0.34;
	if (q.y < rail) {
		float pn_ = q.x / 0.34, f = abs(fract(pn_) - 0.5) * 0.34;
		vec2 b = vec2(0.17 - f, min(rail - 0.05 - q.y, q.y + 1.05));
		float d = min(b.x, b.y) - 0.035;
		c = vec3(0.055, 0.30, 0.27) * (0.75 + 0.25 * vnoise(vec2(q.x * 40.0, q.y * 5.0)));
		c *= 1.0 + 0.55 * smoothstep(0.012, 0.0, abs(d - 0.006)) * (q.y > -0.7 ? -1.0 : 1.0) + 0.12 * step(0.012, d);
		c *= 0.50 + 0.8 * lamp;
	}
	float rl = q.y - rail;
	if (abs(rl) < 0.022) c = vec3(0.62, 0.50, 0.42) * (0.5 + 0.6 * smoothstep(-0.022, 0.012, rl)) * (0.5 + 0.7 * lamp);
	c *= 1.0 - 0.45 * smoothstep(0.07, 0.0, rail - 0.022 - q.y) * step(q.y, rail - 0.022);
	// the awning
	float ax = q.x / 0.155 + run * 0.6 * drive, ai = floor(ax), af = fract(ax) - 0.5;
	float sway = 0.012 * sin(clock * 1.2 + q.x * 3.0) + 0.05 * boom * sin(boom * 26.0 + q.x * 6.0);
	float hem = 0.80 + sway - 0.070 * sqrt(max(1.0 - af * af * 4.0, 0.0));
	c *= 1.0 - 0.55 * smoothstep(0.16, 0.0, hem - q.y);
	if (q.y > hem) {
		float up = (q.y - 0.80 - sway) / 0.32;
		c = mod(ai, 2.0) < 1.0 ? vec3(0.62, 0.030, 0.10) : vec3(0.72, 0.62, 0.54);
		c *= mix(1.0, 0.62, smoothstep(0.0, 1.0, up)) * (0.90 + 0.14 * cos(af * 6.2832));
		if (q.y < 0.80 + sway) c *= 0.82;
		c *= 1.0 - 0.45 * smoothstep(0.008, 0.002, abs(q.y - 0.80 - sway));
		c = mix(c, vec3(0.75, 0.45, 0.10), smoothstep(px * 1.5, 0.0, q.y - hem - 0.007));
		c *= 0.60 + 0.55 * lamp;
	}
	vec2 bl = vec2(af * 0.155, q.y - 0.80 - sway - 0.022);           // bulbs on its hem
	float on_ = mix(0.75 + 0.25 * sin(clock * 1.5 + ai * 2.0), mod(ai + floor(clock * 2.0 + heat_t * 2.0), 3.0) < 1.0 ? 1.7 : 0.25, clamp(drive + boom, 0.0, 1.0));
	float bd = length(bl);
	c = mix(c, vec3(1.0, 0.78, 0.36) * (0.45 + 0.8 * on_), smoothstep(0.0165, 0.0135, bd));
	c += vec3(1.0, 0.52, 0.14) * exp(-bd * 34.0) * 0.55 * on_;
	c *= mix(vec3(1.0), vec3(0.30, 0.16, 0.42), drive * (1.0 - smoothstep(0.05, 0.0, bd)));        // the lights go out; the bulbs stay
	c *= 0.70 * (1.0 + 0.25 * mood.w + 0.4 * boom);
	c = mix(c, c * vec3(1.0, 0.42, 0.40), mood.x * 0.5);
	ALBEDO = shown(c);
}
