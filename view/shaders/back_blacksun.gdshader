shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	// a sky too blue, going wrong toward the sun
	vec2 s = q - vec2(1.14, 0.42);
	float r = length(s), an = atan(s.y, s.x);
	float T = clock * 0.25 + heat_t * 0.2;
	float sw = an + 0.9 / (r + 0.35) + T * 0.2;
	float cl = ifbm(vec2(sw * 1.6, r * 3.0 - T * 0.3) + 5.0);
	c = mix(vec3(1.0, 0.52, 0.22), vec3(0.10, 0.36, 0.78), smoothstep(0.15 + 0.35 * mood.x, 1.15 + 0.7 * mood.x, r + (cl - 0.5) * 0.35));
	c = mix(c, vec3(0.95, 0.88, 0.80), smoothstep(0.55, 0.75, cl) * 0.45);
	float R = 0.24 + 0.012 * beat * heat + 0.17 * mood.x * (1.0 + 0.05 * sin(clock * 2.3));              // it comes nearer as the stack climbs
	float sp = inoise(vec2(an * 4.0, T * 1.4)) * 0.6 + inoise(vec2(an * 13.0, T * 2.2 + 4.0)) * 0.4;
	float cor = exp(-max(r - R, 0.0) * (6.0 - 3.2 * sp - 0.5 * heat));
	c += vec3(1.0, 0.82, 0.55) * cor * 0.9;
	c = mix(c, vec3(1.0, 0.95, 0.85), exp(-abs(r - R) * 70.0));
	c *= smoothstep(R - 0.008, R + 0.006, r);
	float eye = smoothstep(0.55, 1.0, mood.x);                       // and looks
	vec2 e = s / R;
	float lid = abs(e.y) - 0.62 * eye * (1.0 - e.x * e.x * 1.1) * (1.0 - 0.95 * smoothstep(0.97, 1.0, sin(clock * 0.9)));
	if (eye > 0.0 && lid < 0.0) {
		vec2 iq = e - vec2(-0.22, -0.18);
		float ir = length(iq * vec2(1.0, 1.0));
		vec3 ec = mix(vec3(1.0, 0.55, 0.12), vec3(0.75, 0.10, 0.03), smoothstep(0.1, 0.42, ir)) * (0.7 + 0.5 * inoise(vec2(atan(iq.y, iq.x) * 9.0, ir * 5.0)));
		ec = mix(vec3(0.95, 0.88, 0.74), ec, smoothstep(0.44, 0.41, ir));
		ec *= smoothstep(0.06, 0.09, abs(iq.x) + abs(iq.y) * 0.12);
		c = ec * smoothstep(0.0, -0.06, lid);
	}
	// things going up into it, when it is hot
	for (int i = 0; i < 5; i++) {
		float f = fract(T * 0.22 + float(i) * 0.2);
		vec2 o = mix(vec2((ihash(vec2(float(i), 1.0)) - 0.5) * 3.0, -0.4), vec2(1.14, 0.42), f);
		o.x += sin(f * 9.0 + float(i)) * 0.1 * (1.0 - f);
		vec2 d = (q - o) / (0.05 * (1.0 - f * 0.8));
		float a = f * 14.0 + float(i);
		d = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d;
		if (max(abs(d.x), abs(d.y) * 1.4) < 0.5 || (d.y > 0.3 && abs(d.x) + d.y < 1.0)) c = mix(c, vec3(0.05, 0.03, 0.06), max(smoothstep(1.0, 2.5, heat), mood.x));
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
