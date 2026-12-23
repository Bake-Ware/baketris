shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// The city from high above, painted (assets/tex/mutation_city: tools/paint has how), and what lives in it: its windows, the tail
// lights that run down the long road, a storm over it, beams that look for something in the sky and close in on it. One district after the other goes
// dark as the energy rises; in OVERDRIVE all of it comes back at once, in red. The picture's alpha is 0 where the sky is.
uniform sampler2D city : source_color, filter_linear_mipmap, repeat_disable;
uniform float drive = 0.0;         // OVERDRIVE
uniform float blast = 99.0;        // s since a blast
uniform float power = 0.0;         // the energy, 0..1: how much of the city is out, how near the beams are
const vec2 END = vec2(0.826, 0.400);      // where the road ends, on the picture

void fragment() {
	vec2 uv = UV;
	vec4 t = texture(city, uv);
	vec3 c = lin(t.rgb);
	float sky = 1.0 - t.a;
	vec2 q = (uv - END) * vec2(1.6, 1.0);
	float r = length(q);
	float up = -q.y;
	// the sky: airbrushed, teal low down, ink above, a slow smear of cloud lit from under
	float cl = ifbm(vec2(uv.x * 3.0 + clock * 0.008, uv.y * 7.0));
	vec3 night = mix(vec3(0.012, 0.050, 0.066), vec3(0.004, 0.005, 0.012), smoothstep(0.36, 0.05, uv.y));
	night += vec3(0.020, 0.060, 0.070) * smoothstep(0.45, 0.80, cl) * smoothstep(0.0, 0.34, uv.y);
	night += vec3(0.16, 0.02, 0.02) * smoothstep(0.5, 0.85, cl) * (0.25 + 0.5 * mood.x + 0.9 * drive) * smoothstep(0.02, 0.36, uv.y);
	// the storm in it: sheets of light, now here now there, oftener with the energy
	float storm = 0.0;
	for (int i = 0; i < 2; i++) {
		float fi = float(i), t = clock * (0.23 + 0.09 * fi) + heat_t * 0.05 + fi * 7.3, n = floor(t), u = fract(t), hh = ihash(vec2(n, fi + 3.0));
		if (hh < 0.30 + 0.60 * power) { float f = exp(-u * 7.0) * (0.55 + 0.45 * step(0.5, fract(u * 11.0))) * step(u, 0.75), at = ihash(vec2(n, fi + 8.0)); storm += f * exp(-pow((uv.x - at) * 3.4, 2.0)); }
	}
	float puffs = 0.35 + 1.2 * smoothstep(0.38, 0.78, cl);
	night += mix(vec3(0.42, 0.72, 0.80), vec3(1.0, 0.24, 0.16), drive * 0.8) * storm * puffs * (0.35 + 0.55 * power) * smoothstep(0.42, 0.10, uv.y);
	// beams, that sweep, and come together on one spot when the energy is high
	float beams = 0.0;
	vec2 spot = vec2(0.845 + 0.025 * sin(clock * 0.31), 0.085 + 0.02 * cos(clock * 0.37));
	for (int i = 0; i < 6; i++) {
		float fi = float(i);
		vec2 o = vec2(0.07 + 0.172 * fi, 0.44), to = (spot - o) * vec2(1.6, -1.0);
		if (i < 2) to = (vec2(0.17, 0.06) - o) * vec2(1.6, -1.0);
		float an = mix(0.46 * sin((clock * 0.17 + heat_t * 0.04) * (1.0 + 0.13 * fi) + fi * 2.4), atan(to.x, to.y), smoothstep(0.35, 0.95, power) * 0.94);
		vec2 d = (uv - o) * vec2(1.6, -1.0);
		float al = d.x * cos(an) - d.y * sin(an), ay = d.x * sin(an) + d.y * cos(an);
		float w = 0.004 + 0.045 * ay;
		beams += smoothstep(w, w * 0.80, abs(al)) * step(0.0, ay) * exp(-ay * 2.6) * step(fi, 2.5 + 4.0 * power) * (0.8 + 0.2 * ifbm(vec2(ay * 9.0 - clock * 0.1, al * 20.0)));
	}
	night += mix(vec3(0.42, 0.66, 0.66), vec3(0.95, 0.40, 0.32), drive * 0.7) * min(beams, 1.6) * 0.42;
	// the haze where the road ends
	float puff = blast < 3.0 ? smoothstep(0.0, 0.2, blast) * smoothstep(3.0, 0.8, blast) : 0.0;
	float glow = exp(-r * 6.5) * (0.10 + 0.05 * heat + 0.8 * puff);
	night += mix(vec3(0.42, 0.80, 0.84), vec3(1.0, 0.26, 0.14), max(drive, puff)) * glow;
	vec3 white = vec3(1.0, 0.97, 0.93);
	// the windows: some go out, some come on; brighter with the energy. A blast takes the power, and it comes back from the far end
	vec2 wc = floor(uv * vec2(168.0, 104.0));
	float h = ihash(wc), warm = smoothstep(0.30, 0.55, max(c.r, c.g)) * smoothstep(0.02, 0.18, c.r - c.b + 0.10);
	float on_ = step(0.12, fract(h * 13.0 + floor(clock * 0.11 + h * 7.0) * 0.37));
	float cutoff = blast < 6.0 ? smoothstep(0.0, 0.12, blast - 0.25) * smoothstep(0.35, -0.05, (blast - 0.9) * 0.55 - r + h * 0.15) : 0.0;
	float red = smoothstep(0.10, 0.30, c.r - max(c.g, c.b) * 1.5);
	float lit = mix(1.0, (0.25 + 0.75 * on_) * (1.0 + 0.22 * heat * (0.6 + 0.4 * beat)), warm * (1.0 - red));
	c *= lit * (1.0 - 0.80 * cutoff * max(warm, red * 0.6));
	// more of them than anybody could paint, small, on the dark fronts
	vec2 sm = uv * vec2(336.0, 190.0), si = floor(sm), sf = fract(sm); float sh = ihash(si + 40.0), dk = smoothstep(0.030, 0.006, dot(c, vec3(0.3, 0.6, 0.1))) * (1.0 - sky) * smoothstep(0.30, 0.36, uv.y);
	float win = step(sh, 0.05 + 0.42 * smoothstep(0.42, 0.70, ihash(floor(uv * vec2(42.0, 9.0)) + 3.0))) * step(0.22, sf.x) * step(sf.x, 0.72) * step(0.25, sf.y) * step(sf.y, 0.70) * step(0.06, fract(sh * 57.0 + floor(clock * 0.16 + sh * 23.0) * 0.31));
	vec3 wc_ = sh * 7.0 - floor(sh * 7.0) < 0.6 ? vec3(1.0, 0.70, 0.36) : vec3(0.55, 0.92, 0.90);
	c += wc_ * win * dk * 0.55 * (1.0 - 0.8 * cutoff);
	// a district at a time goes out; what is left stands in the storm's light; and in OVERDRIVE every one is on, red
	vec2 dc = uv * vec2(9.0, 5.0) + 0.25 * vec2(sin(uv.y * 21.0), 0.0), di = floor(dc); float dh = ihash(di + 11.0), off_ = smoothstep(dh - 0.03, dh + 0.03, power * 0.92 - 0.10) * (1.0 - drive);
	off_ *= 1.0 - 0.8 * step(0.5, fract(clock * 9.0 + dh * 5.0)) * smoothstep(0.05, 0.0, abs(power * 0.92 - 0.10 - dh));
	float lum_ = dot(c, vec3(0.3, 0.6, 0.1)), isw = max(win * dk, smoothstep(0.16, 0.34, lum_) * smoothstep(0.55, 0.35, uv.y + 0.0) + warm) * (1.0 - red);
	c = mix(c, c * vec3(0.10, 0.16, 0.20), clamp(off_ * isw * 1.3, 0.0, 1.0)); c *= 1.0 - 0.35 * off_ * (1.0 - red);
	c = mix(c, vec3(1.5, 0.16, 0.08) * (lum_ * 1.5 + 0.10) * (0.75 + 0.45 * beat), drive * clamp(isw, 0.0, 1.0) * 0.92); c = mix(c, vec3(1.15, 0.20, 0.15) * lum_ * 1.3, drive * 0.72 * (1.0 - red));
	c += vec3(0.35, 0.60, 0.66) * storm * (0.02 + 0.9 * lum_) * (0.4 + power) * (1.0 - 0.7 * drive);
	// the road: pulses of light run along the trails, red away from us and pale towards us; how fast is how far they are
	float along = 0.16 / (END.x + 0.03 - uv.x);
	float run = clock * 0.9 + heat_t * 0.9;
	float a1 = inoise(vec2(along * 34.0 - run * 3.2, floor(uv.y * 90.0) * 0.2)), a2 = inoise(vec2(along * 13.0 - run * 2.0, 5.0));
	float pulse = 0.55 + 1.1 * smoothstep(0.45, 0.80, a1) + 0.7 * smoothstep(0.55, 0.8, a2);
	c = mix(c, c * pulse * (1.0 + 0.30 * heat) + vec3(0.20, 0.0, 0.0) * red * pulse, red);
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	c += mix(vec3(0.45, 0.66, 0.66), vec3(0.9, 0.2, 0.1), puff) * (0.05 + 1.2 * l) * glow;
	// a blast's ring goes over the roofs
	float ring = blast < 2.4 ? exp(-pow((r - blast * 0.62) * 16.0, 2.0)) * smoothstep(2.4, 0.6, blast) : 0.0;
	c += white * ring * (0.10 + 1.5 * l);
	// mist lies in the streets
	float mist = ifbm(vec2(uv.x * 4.0 - clock * 0.02, uv.y * 6.0 + clock * 0.012));
	c = mix(c, vec3(0.05, 0.12, 0.14) + vec3(0.10, 0.01, 0.01) * mood.x, smoothstep(0.42, 0.85, mist) * 0.42 * smoothstep(0.34, 0.62, uv.y));
	c = mix(c, night, sky);
	ALBEDO = shown(c);
}
