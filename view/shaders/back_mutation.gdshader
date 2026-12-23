shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// The city from high above, painted (assets/tex/mutation_city: tools/paint has how), and what lives in it: its windows, the tail
// lights that run down the long road, beams that look for something in the sky, and far off where the road ends a dome of white
// light that grows with the energy. The picture's alpha is 0 where the sky is.
uniform sampler2D city : source_color, filter_linear_mipmap, repeat_disable;
uniform float drive = 0.0;         // OVERDRIVE
uniform float blast = 99.0;        // s since a blast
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
	night += vec3(0.16, 0.02, 0.02) * smoothstep(0.5, 0.85, cl) * (0.25 + 0.5 * mood.x + 0.25 * drive) * smoothstep(0.02, 0.36, uv.y);
	// beams
	float beams = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		vec2 o = vec2(0.10 + 0.30 * fi + 0.22 * step(1.5, fi), 0.42);
		float an = 0.42 * sin((clock * 0.21 + heat_t * 0.12) * (1.0 + 0.3 * fi) + fi * 2.4) - 0.15 + 0.12 * fi;
		vec2 d = (uv - o) * vec2(1.6, -1.0);
		float al = d.x * cos(an) - d.y * sin(an), ay = d.x * sin(an) + d.y * cos(an);
		float w = 0.006 + 0.085 * ay;
		beams += smoothstep(w, w * 0.80, abs(al)) * step(0.0, ay) * exp(-ay * 3.4) * (0.8 + 0.2 * ifbm(vec2(ay * 9.0 - clock * 0.1, al * 20.0)));
	}
	night += vec3(0.42, 0.66, 0.66) * beams * 0.42;
	// the dome: a hard white edge, as it is painted, and light round it
	float puff = blast < 3.0 ? smoothstep(0.0, 0.35, blast) * smoothstep(3.0, 0.8, blast) : 0.0;
	float R = 0.030 + 0.042 * heat + 0.055 * drive + 0.006 * beat * heat + 0.17 * puff;
	float dome = smoothstep(R, R - 0.004, r);
	float shell = smoothstep(0.010, 0.0, abs(r - R - 0.012 - 0.01 * puff)) * 0.6;
	float glow = exp(-max(r - R, 0.0) * (9.0 - 1.6 * heat)) * (0.30 + 0.16 * heat);
	vec3 white = vec3(1.0, 0.97, 0.93);
	night = mix(night, white, clamp(dome * (0.72 + 0.28 * smoothstep(0.0, R, r)), 0.0, 1.0));
	night += white * shell + vec3(0.62, 0.86, 0.88) * glow;
	float ray = pow(vnoise(vec2(atan(q.y, q.x) * 9.0, clock * 0.15)), 3.0) * exp(-r * 3.0) * (0.10 + 0.25 * heat);
	night += vec3(0.75, 0.90, 0.88) * ray * step(R, r);
	// the windows: some go out, some come on; brighter with the energy. A blast takes the power, and it comes back from the far end
	vec2 wc = floor(uv * vec2(168.0, 104.0));
	float h = ihash(wc), warm = smoothstep(0.30, 0.55, max(c.r, c.g)) * smoothstep(0.02, 0.18, c.r - c.b + 0.10);
	float on_ = step(0.12, fract(h * 13.0 + floor(clock * 0.11 + h * 7.0) * 0.37));
	float cutoff = blast < 6.0 ? smoothstep(0.0, 0.12, blast - 0.25) * smoothstep(0.35, -0.05, (blast - 0.9) * 0.55 - r + h * 0.15) : 0.0;
	float red = smoothstep(0.10, 0.30, c.r - max(c.g, c.b) * 1.5);
	float lit = mix(1.0, (0.25 + 0.75 * on_) * (1.0 + 0.22 * heat * (0.6 + 0.4 * beat)), warm * (1.0 - red));
	c *= lit * (1.0 - 0.80 * cutoff * max(warm, red * 0.6));
	// the road: pulses of light run along the trails, red away from us and pale towards us; how fast is how far they are
	float along = 0.16 / (END.x + 0.03 - uv.x);
	float run = clock * 0.9 + heat_t * 0.9;
	float a1 = inoise(vec2(along * 34.0 - run * 3.2, floor(uv.y * 90.0) * 0.2)), a2 = inoise(vec2(along * 13.0 - run * 2.0, 5.0));
	float pulse = 0.55 + 1.1 * smoothstep(0.45, 0.80, a1) + 0.7 * smoothstep(0.55, 0.8, a2);
	c = mix(c, c * pulse * (1.0 + 0.30 * heat) + vec3(0.20, 0.0, 0.0) * red * pulse, red);
	// what the dome throws on the city: along the edges that face it, and into the haze between
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	c += (vec3(0.45, 0.66, 0.66) * (0.10 + 2.2 * l) * glow * 0.9 + vec3(0.10, 0.15, 0.16) * exp(-r * 5.0) * heat * 0.4);
	// a blast's ring goes over the roofs
	float ring = blast < 2.4 ? exp(-pow((r - blast * 0.62) * 16.0, 2.0)) * smoothstep(2.4, 0.6, blast) : 0.0;
	c += white * ring * (0.10 + 1.5 * l);
	// mist lies in the streets
	float mist = ifbm(vec2(uv.x * 4.0 - clock * 0.02, uv.y * 6.0 + clock * 0.012));
	c = mix(c, vec3(0.05, 0.12, 0.14) + vec3(0.10, 0.01, 0.01) * mood.x, smoothstep(0.42, 0.85, mist) * 0.42 * smoothstep(0.34, 0.62, uv.y));
	c = mix(c, night, sky);
	ALBEDO = shown(c);
}
