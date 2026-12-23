shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// Our germs. custom: what it is (four kinds: a hairy bun with a big and a small eye, a bean with one eye and a whip of a tail, a jelly
// with three eyes in a row, a bunch of balls with an eye each), a seed, how far it swims, how fast. They watch the falling piece, blink,
// screw their eyes up at a clear, are thrown about by a blast and see stars; and when the stack is high they grin.
global uniform vec4 piece_at;
uniform float boom_t = 99.0;
uniform float drive = 0.0;
varying flat vec4 cu;
varying flat vec2 look;
varying flat float ouch;
void vertex() {
	cu = INSTANCE_CUSTOM;
	vec3 at = MODEL_MATRIX[3].xyz;
	float sd = cu.y;
	float t = (clock * 0.45 + heat_t * 0.30) * (0.6 + 0.8 * cu.w) + sd * 40.0;
	vec2 sw = vec2(sin(t) + 0.4 * sin(t * 2.3), 0.7 * sin(t * 1.4 + 1.0)) * cu.z;
	float hit = boom_t < 3.0 ? exp(-boom_t * 1.1) : 0.0;
	ouch = clamp(max(mood.w * 1.6, smoothstep(3.0, 2.2, boom_t)), 0.0, 1.0);
	sw += vec2(sin(boom_t * 9.0 + sd * 50.0), cos(boom_t * 7.3 + sd * 30.0)) * hit * cu.z * 0.7;
	float rot = 0.22 * sin(t * 1.7) + hit * sin(boom_t * 5.0 + sd * 9.0) * 3.0;
	float sq = 1.0 + 0.05 * sin(clock * 3.0 + sd * 20.0) + 0.10 * beat * heat * 0.33 - 0.22 * mood.w;
	vec2 v = VERTEX.xy * vec2(1.0 / sq, sq);
	v = vec2(v.x * cos(rot) - v.y * sin(rot), v.x * sin(rot) + v.y * cos(rot));
	float s = length(MODEL_MATRIX[0].xyz);
	VERTEX.xy = v + sw / s;
	vec2 d = piece_at.xy - at.xy;
	look = d / (length(d) + 3.0);
	look = vec2(look.x * cos(rot) + look.y * sin(rot), look.y * cos(rot) - look.x * sin(rot));
}
void eye(inout vec3 c, inout float a, vec2 p, float r, float px, float sh) {
	float d = length(p) - r;
	if (d > 0.08) return;
	float shut = max(ouch, smoothstep(0.96, 0.99, sin(clock * 0.9 + cu.y * 60.0 + sh)));
	vec3 w = vec3(0.97, 0.97, 0.90) * (0.72 + 0.35 * smoothstep(-r, r, p.y));
	vec2 q = p - look * r * 0.48;
	w = mix(w, vec3(0.015, 0.012, 0.03), smoothstep(px, -px, length(q) - r * 0.52));
	w = mix(w, vec3(1.0), smoothstep(px, -px, length(q - vec2(-0.16, 0.20) * r) - r * 0.17));
	vec3 lid = c * 0.80;
	if (shut > 0.5) {                               // > or <, squeezed
		float s = cu.x > 0.5 ? 1.0 : -1.0;
		float l = abs(abs(p.y) - (p.x * s + r * 0.45) * 0.75) - r * 0.13;
		w = mix(lid, vec3(0.03, 0.01, 0.04), smoothstep(px, -px, max(l, abs(p.x) - r * 0.6)));
	}
	c = mix(c, vec3(0.03, 0.015, 0.04), smoothstep(px, -px, d - r * 0.10));
	c = mix(c, w, smoothstep(px, -px, d));
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.4, -2.4);
	float px = fwidth(p.x) * 1.3, k = floor(cu.x * 4.0), sd = cu.y * 30.0;
	float an = atan(p.y, p.x), r = length(p);
	float d; vec3 col; float mouth_y = -0.30;
	float wob = 0.03 * sin(an * 3.0 + clock * 2.0 + sd) + 0.02 * sin(an * 5.0 - clock * 2.7);
	if (k < 0.5) {                                   // the bun: hairs all round that wave
		col = vec3(0.62, 0.20, 0.86);
		float h = abs(fract(an / 6.2832 * 22.0 + 0.10 * sin(clock * 4.0 + an * 3.0 + r * 7.0)) - 0.5) * 2.0;
		float hair = max(h * 0.18 - 0.055 + max(r - 0.62, 0.0) * 0.16, r - 0.86);
		d = min(r - 0.62 - wob, hair);
	} else if (k < 1.5) {                            // the bean, and its whip
		col = vec3(0.98, 0.44, 0.10);
		vec2 q = p - vec2(0.10, 0.10 * cos(p.x * 2.4));
		q.x -= clamp(q.x, -0.30, 0.30);
		d = length(q) - 0.40 - wob * 0.6;
		float tl = abs(p.y - 0.10 - 0.13 * sin(p.x * 11.0 + clock * 9.0) * smoothstep(-0.4, -0.8, p.x)) - 0.045 * smoothstep(-1.2, -0.6, p.x);
		d = min(d, max(tl, max(p.x + 0.5, -p.x - 1.12)));
	} else if (k < 2.5) {                            // the jelly: a cap with a frilled hem
		col = vec3(0.05, 0.66, 0.70);
		vec2 q = p - vec2(0.0, 0.02);
		float hem = -0.42 + 0.09 * sin(p.x * 13.0 + clock * 5.0);
		d = max(length(q * vec2(0.95, 1.0)) - 0.76 - wob, hem - p.y);
		mouth_y = -0.24;
	} else {                                         // the bunch
		col = vec3(0.52, 0.80, 0.10);
		d = 9.0;
		for (int i = 0; i < 4; i++) {
			float fi = float(i);
			vec2 o = i == 3 ? vec2(0.02, -0.42) : vec2(-0.44 + 0.46 * fi, 0.18 + 0.16 * mod(fi, 2.0));
			d = min(d, length(p - o - 0.03 * vec2(sin(clock * 2.0 + fi * 2.0), cos(clock * 2.3 + fi))) - 0.37);
		}
		mouth_y = -0.42;
	}
	float a = smoothstep(px, -px, d);
	vec3 c = col * (0.50 + 0.65 * smoothstep(-0.8, 0.8, p.y + p.x * -0.3));
	c = mix(c, col * 1.25 + 0.16, smoothstep(0.30, 0.0, length(p - vec2(-0.28, 0.40)) - 0.02) * 0.6);
	float spots = smoothstep(0.36, 0.30, length(fract(p * 2.6 + sd) - 0.5) + 0.22 * ihash(floor(p * 2.6 + sd)));
	c = mix(c, col * 0.62, spots * 0.55);
	c = mix(c, col * 0.18, smoothstep(-0.07 - px, -0.045, d));                                  // its skin, drawn with a brush
	float grin = max(mood.x, 0.0) * (1.0 - ouch);
	vec2 m = p - vec2(k > 0.5 && k < 1.5 ? 0.16 : 0.0, mouth_y);
	float mo = ouch > 0.5 ? length(m * vec2(1.0, 0.8)) - 0.075 : max(abs(m.y - (0.6 + 0.8 * grin) * m.x * m.x * 2.0 * (1.0 + grin)) - 0.028 - 0.07 * grin * smoothstep(0.2, 0.0, abs(m.x)), abs(m.x) - 0.15 - 0.10 * grin);
	c = mix(c, vec3(0.05, 0.01, 0.04), smoothstep(px, -px, mo));
	if (k < 0.5) { eye(c, a, p - vec2(-0.18, 0.12), 0.23, px, 0.0); eye(c, a, p - vec2(0.24, 0.16), 0.14, px, 0.0); }
	else if (k < 1.5) eye(c, a, p - vec2(0.24, 0.20), 0.22, px, 0.0);
	else if (k < 2.5) for (int i = 0; i < 3; i++) eye(c, a, p - vec2(-0.36 + 0.36 * float(i), 0.18 + (i == 1 ? 0.10 : 0.0)), i == 1 ? 0.19 : 0.14, px, 0.0);
	else for (int i = 0; i < 3; i++) eye(c, a, p - vec2(-0.44 + 0.46 * float(i), 0.20 + 0.16 * mod(float(i), 2.0)), 0.16, px, 2.0 * float(i));
	if (boom_t < 3.0 && boom_t > 0.3) {                                                        // stars go round its head
		float t = clock * 5.0;
		for (int i = 0; i < 3; i++) {
			vec2 o = vec2(cos(t + float(i) * 2.094) * 0.72, 0.86 + 0.14 * sin(t + float(i) * 2.094));
			vec2 q = abs(p - o);
			float s = smoothstep(px, -px, max(q.x + q.y - 0.10, min(q.x, q.y) - 0.022));
			c = mix(c, vec3(1.0, 0.85, 0.25), s); a = max(a, s);
		}
	}
	ALBEDO = shown(c * (1.0 + 0.10 * heat));
	ALPHA = a * 0.97;
}
