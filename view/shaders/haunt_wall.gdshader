shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "haunt.gdshaderinc"
uniform int what = 0;             // 0 the wall, 1 the floor
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float petal(vec2 q, float n, float a0, float a1) { float a = atan(q.x, q.y); return length(q) - (a0 + a1 * abs(cos(a * n * 0.5))); }
void fragment() {
	vec3 c, n = vec3(0.0, 0.0, 1.0);
	vec2 p = wp.xy;
	float shine = 0.0;
	if (what == 0) {
		float px = fwidth(p.x) + fwidth(p.y);
		if (p.y > 3.6) {                                     // paper: a flower between two ogees, silk on dull
			vec2 g = p / vec2(3.4, 4.6);
			g.y += 0.5 * mod(floor(g.x), 2.0);
			vec2 f = fract(g) - 0.5, q = vec2(abs(f.x) * 3.4, f.y * 4.6);
			float og = abs(q.x - 1.36 * (0.5 + 0.5 * cos(f.y * 6.28318)) - 0.10) - 0.07;
			float fl = petal(q - vec2(0.0, 0.25), 6.0, 0.22, 0.42);
			fl = max(fl, 0.10 - abs(petal(q - vec2(0.0, 0.25), 6.0, 0.08, 0.20)));
			float le = length((q - vec2(0.42, -0.95)) * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * vec2(1.0, 2.6)) - 0.44;
			float st = max(q.x - 0.05, abs(q.y + 0.9) - 0.65);
			float tip = length((q - vec2(0.0, 1.45)) * vec2(1.6, 1.0)) - 0.34;
			float m = min(min(min(og, fl), min(le, st)), tip);
			float k = smoothstep(px, -px, m);
			float worn = vnoise(p * 0.55) * 0.6 + vnoise(p * 2.3) * 0.4;
			c = mix(vec3(0.028, 0.095, 0.085), vec3(0.085, 0.210, 0.160), k * (0.55 + 0.45 * smoothstep(0.25, 0.6, worn)));
			c *= 0.80 + 0.35 * worn;
			shine = k * 0.5;
			float peel = smoothstep(0.74, 0.76, vnoise(p * 0.33 + 7.0) * 0.8 + vnoise(p * 1.9 + 3.0) * 0.2);                 // torn here and there
			c = mix(c, vec3(0.20, 0.17, 0.13) * (0.7 + 0.5 * vnoise(p * 6.0)), peel);
			c *= 1.0 - 0.45 * smoothstep(0.012, 0.0, abs(vnoise(p * 0.33 + 7.0) * 0.8 + vnoise(p * 1.9 + 3.0) * 0.2 - 0.745));
			c *= 1.0 - 0.6 * smoothstep(1.2, 0.0, p.y - 3.9);
		} else {                                             // panels
			vec2 g = vec2(fract(p.x / 3.4) - 0.5, (p.y - 0.2) / 3.4) * 3.4;
			vec2 e2 = vec2(1.36, 2.4) - abs(g - vec2(0.0, 0.2));
			float e = min(e2.x, e2.y);
			float gr = vnoise(vec2(p.x * 7.0, p.y * 0.7)) * 0.6 + vnoise(vec2(p.x * 19.0, p.y * 1.6)) * 0.4;
			c = vec3(0.115, 0.050, 0.026) * (0.55 + 0.8 * gr);
			float bev = smoothstep(0.0, 0.16, e) * smoothstep(0.34, 0.18, e);
			n = normalize(vec3((e2.x < e2.y ? vec2(sign(g.x), 0.0) : vec2(0.0, sign(g.y - 0.2))) * bev * 0.9, 1.0));
			c *= 1.0 - 0.6 * smoothstep(0.05, 0.0, abs(e));
			shine = 0.35;
		}
		float ra = p.y - 3.6;                                    // a rail along it, and one under the ceiling
		float r2 = p.y - 23.0;
		float rl = min(abs(ra), abs(r2 * 0.6)) - 0.26;
		if (rl < 0.0) {
			float v = (abs(ra) < 0.26 ? ra : r2 * 0.6) / 0.26;
			c = vec3(0.15, 0.066, 0.032) * (0.7 + 0.5 * vnoise(vec2(p.x * 1.2, p.y * 14.0)));
			n = normalize(vec3(0.0, sin(v * 5.0) * 0.9 + v * 0.5, 1.0));
			shine = 0.6;
		}
		vec3 l = hm_light(wp, n);
		// the lightning throws the window on the wall, bars and all
		vec2 wq = vec2(abs(p.x) - 20.0 - (p.y - 12.0) * 0.28, p.y - 13.0);
		float win = smoothstep(0.3, 0.0, max(abs(wq.x) - 3.4, abs(wq.y) - 6.5)) * smoothstep(0.10, 0.22, abs(fract(wq.x / 2.27 + 0.5) - 0.5) * 2.27) * smoothstep(0.10, 0.22, abs(fract(wq.y / 2.6) - 0.5) * 2.6);
		float br = smoothstep(0.52, 0.60, vnoise(vec2(wq.x * 0.9 + wq.y * 0.5, wq.y * 0.25 - wq.x * 0.1) + 0.2 * sin(clock * 0.9)));       // a branch before it
		l = l + vec3(0.75, 0.88, 1.0) * bolt * win * (1.0 - 0.8 * br) * 1.7;
		c = c * l * 2.1 + shine * pow(max(n.z, 0.0), 2.0) * l * 0.035;
	} else {
		vec2 g = floor(wp.xz / 2.2 + 0.5);
		c = mix(vec3(0.30, 0.28, 0.25), vec3(0.020, 0.028, 0.032), mod(g.x + g.y, 2.0));
		vec2 f = fract(wp.xz / 2.2 + 0.5) - 0.5;
		c *= 0.75 + 0.45 * vnoise(wp.xz * 1.3) - 0.35 * smoothstep(0.02, 0.0, abs(vnoise(wp.xz * 0.9 + 4.0) - 0.5));
		c *= 1.0 - 0.6 * smoothstep(0.46, 0.49, max(abs(f.x), abs(f.y)));
		c *= hm_light(wp, vec3(0.0, 1.0, 0.0)) * 1.7;
		c += hm_fire() * hm_lit(0.3) * exp(-pow((abs(wp.x) - 17.4) * 0.45, 2.0)) * 0.12 * (0.7 + 0.5 * vnoise(vec2(wp.x * 3.0, wp.z * 0.8)));
	}
	ALBEDO = shown(max(c, 0.0));
}
