shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "haunt.gdshaderinc"
uniform float hand = 0.0;         // the time, as it sees it
varying vec2 p;
varying vec3 wp;
void vertex() { p = VERTEX.xy; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float seg(vec2 q, vec2 a, vec2 b) { vec2 d = b - a; return length(q - a - d * clamp(dot(q - a, d) / dot(d, d), 0.0, 1.0)); }
void fragment() {                 // a long-case clock's front, 3 wide, 10 high
	float px = (fwidth(p.x) + fwidth(p.y)) * 0.8;
	float gr = vnoise(vec2(p.x * 9.0, p.y * 0.9)) * 0.6 + vnoise(vec2(p.x * 23.0, p.y * 2.0)) * 0.4;
	vec3 c = mix(vec3(0.080, 0.026, 0.012), vec3(0.25, 0.095, 0.040), gr);
	vec3 l = hm_light(wp, vec3(0.0, 0.0, 1.0)), em = vec3(0.0);
	vec2 q = p - vec2(0.0, 3.1);
	float r = length(q), e = 1.5 - abs(p.x);
	c *= 1.0 - 0.55 * smoothstep(0.10, 0.0, e);
	float ps = max(abs(p.x) - 0.80, abs(p.y + 0.55) - 1.95);                               // the pendulum's door
	c *= 1.0 - 0.6 * smoothstep(0.07, 0.0, abs(ps - 0.10));
	c = mix(c, c * 1.5, smoothstep(px, -px, abs(ps - 0.05) - 0.035));
	if (ps < 0.0) {
		c = vec3(0.010, 0.012, 0.016) + vec3(0.03, 0.018, 0.010) * vnoise(p * vec2(8.0, 1.0));
		float an = 0.26 * sin(clock * 2.2) * (1.0 + drive_) + 0.5 * sin(boom_ * 15.0) * exp(-boom_ * 1.2);
		vec2 t = vec2(0.0, 1.5), b = t + vec2(sin(an), -cos(an)) * 2.75;
		c = mix(c, vec3(0.50, 0.30, 0.09), smoothstep(px, -px, seg(p, t, b) - 0.025));
		float br = length(p - b);
		vec2 m = (p - b) / 0.34;
		c = mix(c, vec3(0.80, 0.48, 0.14) * (0.45 + 0.75 * max(dot(vec3(m, sqrt(max(1.0 - dot(m, m), 0.0))), vec3(-0.4, 0.6, 0.69)), 0.0)) * 1.5, smoothstep(px, -px, br - 0.34));
		c += vec3(0.4, 0.5, 0.6) * smoothstep(0.10, 0.0, abs(p.x + 0.25 + (p.y + 0.5) * 0.12)) * 0.05;
	}
	float pl = max(abs(p.x) - 1.05, abs(p.y + 3.95) - 0.62);
	c *= 1.0 - 0.6 * smoothstep(0.06, 0.0, abs(pl));
	if (r < 1.28) {
		c = mix(vec3(0.62, 0.38, 0.12), vec3(0.75, 0.70, 0.55), smoothstep(px, -px, r - 1.10)) * (0.85 + 0.2 * vnoise(q * 4.0));
		float a = atan(q.x, q.y), tk = abs(fract(a / 6.28318 * 12.0 + 0.5) - 0.5) / 12.0 * 6.28318 * r;
		c = mix(c, vec3(0.03, 0.02, 0.02), smoothstep(px, -px, max(tk - 0.045, abs(r - 0.90) - 0.12)));
		c = mix(c, vec3(0.03, 0.02, 0.02), smoothstep(px, -px, abs(r - 0.70) - 0.012));
		vec2 f = q;                                              // it has a face, of sorts
		c = mix(c, vec3(0.30, 0.20, 0.14), smoothstep(px, -px, length(vec2(abs(f.x) - 0.20, f.y - 0.16)) - 0.050));
		c = mix(c, vec3(0.30, 0.20, 0.14), smoothstep(px, -px, abs(length(f - vec2(0.0, 0.02)) - 0.34) - 0.022) * step(f.y, -0.14));
		float m = hand, h = hand / 12.0;
		c = mix(c, vec3(0.02), smoothstep(px, -px, seg(q, vec2(0.0), vec2(sin(h), cos(h)) * 0.55) - 0.045));
		c = mix(c, vec3(0.02), smoothstep(px, -px, seg(q, vec2(0.0), vec2(sin(m), cos(m)) * 0.86) - 0.028));
		c = mix(c, vec3(0.6, 0.35, 0.1), smoothstep(px, -px, r - 0.08));
		em += c * (0.20 + 0.25 * danger_) * mix(vec3(1.0, 0.9, 0.7), vec3(0.4, 1.0, 0.6), danger_);
	}
	c *= 1.0 - 0.5 * smoothstep(0.08, 0.0, abs(r - 1.32));
	ALBEDO = shown(c * l * 2.2 + em);
}
