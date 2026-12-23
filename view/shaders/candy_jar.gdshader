shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_back;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// A jar and all that is in it, on one round mesh, lit by hand. INSTANCE_CUSTOM: x which sweets, y how full, z a seed, w 1 a globe.
global uniform vec4 gust;
uniform float jolt = 0.0;                 // how far they have been thrown about (it only adds up)
uniform float jump = 0.0;                 // 1 as a blast goes off, going
uniform float drive = 0.0;
uniform float R = 1.5;
uniform float H = 4.0;
varying flat vec4 cu;
varying vec3 op;
varying vec3 vn;
void vertex() {
	cu = INSTANCE_CUSTOM;
	vec3 at = MODEL_MATRIX[3].xyz;
	float s = cu.z * 40.0;
	float hop = max(sin(clamp(1.0 - jump, 0.0, 0.5) * 6.2832), 0.0) * step(0.001, jump);
	VERTEX.y += hop * (0.35 + 0.5 * fract(s)) * H * 0.25;
	VERTEX.x += (VERTEX.y + H * 0.5) * 0.05 * sin(clock * 40.0 + s) * gust.x * gust.x + (VERTEX.y + H * 0.5) * 0.14 * sin(jump * 26.0 + s) * jump;
	op = VERTEX;
	vn = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * NORMAL);
}
vec3 hue(float h) {
	h = fract(h) * 7.0;
	return h < 1.0 ? vec3(0.80, 0.035, 0.12) : h < 2.0 ? vec3(0.90, 0.42, 0.03) : h < 3.0 ? vec3(0.16, 0.52, 0.04) : h < 4.0 ? vec3(0.03, 0.27, 0.72)
		: h < 5.0 ? vec3(0.42, 0.06, 0.62) : h < 6.0 ? vec3(0.85, 0.16, 0.02) : vec3(0.88, 0.72, 0.62);
}
void fragment() {
	float kd = floor(cu.x * 6.0 + 0.5), sd = cu.z * 37.0;
	float globe = step(0.5, cu.w);
	float a = atan(op.x, op.z);
	vec2 p = vec2(a * R * 0.92, op.y);
	float slosh = 0.10 * sin(a * 2.0 + clock * 6.0) * gust.x + 0.05 * sin(a * 3.0 + sd);
	float top = mix(-H * 0.5, H * 0.5, cu.y) + slosh;
	vec3 c = vec3(0.0);
	float in_ = 0.0;
	vec3 n = vec3(vn.xy, max(vn.z, 0.0));
	float cell_ = kd == 0.0 ? 2.1 : kd == 1.0 ? 1.7 : kd == 2.0 ? 2.7 : kd == 4.0 ? 2.0 : 1.8;
	if (globe > 0.5) cell_ = 2.4;
	if (kd == 3.0) {                                                  // sticks of rock, stood up in it
		float sx = p.x * 3.0 + 0.10 * p.y * sin(sd) + 0.05 * sin(jolt * 5.0 + floor(p.x * 3.0));
		float i = floor(sx), f = fract(sx) - 0.5, h = ihash(vec2(i, sd));
		float t = top + 0.65 * (h - 0.35) + 0.12 * sin(jolt * 7.0 + h * 40.0);
		in_ = step(op.y, t);
		float z = sqrt(max(1.0 - f * f * 4.0, 0.0));
		float st = fract(p.y * 1.5 + 0.35 * asin(clamp(f * 2.0, -1.0, 1.0)) + h * 7.0 + drive * clock * 0.7);
		c = mix(vec3(0.80, 0.68, 0.62), hue(h * 5.0 + sd), step(0.45, st));
		c *= 0.30 + 0.75 * z;
		c += vec3(0.9) * pow(max(1.0 - abs(f + 0.17) * 6.0, 0.0), 2.0) * 0.22;
	} else {
		vec2 g = p * cell_ + vec2(sd, jolt * 1.7 + sd);
		vec2 i0 = floor(g);
		float best = 9.0, second = 9.0;
		vec2 bi = vec2(0.0), be = vec2(0.0);
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 i = i0 + vec2(float(x), float(y));
			float h = ihash(i);
			vec2 o = 0.30 * vec2(sin(h * 40.0 + jolt * 3.0), cos(h * 61.0 + jolt * 4.0));
			vec2 e = g - i - 0.5 - o;
			float d = dot(e, e);
			if (d < best) { second = best; best = d; bi = i; be = e; } else second = min(second, d);
		}
		float mid = (bi.y + 0.5 - jolt * 1.7 - sd) / cell_;                 // (where this one lies)
		in_ = step(mid, top);
		float h = ihash(bi + 17.0);
		float r = sqrt(best), an = h * 30.0;
		vec2 dr = vec2(cos(an), sin(an));
		float along = dot(be, dr), across = dot(be, vec2(-dr.y, dr.x));
		float z = sqrt(max(1.0 - best / 0.42, 0.0));
		vec3 base = globe > 0.5 ? hue(h * 5.0) : hue(cu.z * 7.0 + (kd == 2.0 || kd == 4.0 ? h * 3.0 : floor(h * 2.0) * 0.143));
		if (kd == 1.0) base = mix(base, vec3(0.85, 0.74, 0.66), step(0.5, fract(across * 2.6 + 0.35 * along * along)));      // humbugs
		else if (kd == 2.0) z = sqrt(max(1.0 - (along * along * 0.8 + across * across * 2.4) / 0.36, 0.0));                    // beans
		else if (kd == 4.0) base = mix(base, base * 1.25 + 0.06, step(0.55, ihash(floor(g * 7.0))));                             // sugared
		else if (kd == 5.0) base = mix(vec3(0.80, 0.70, 0.64), base, step(0.5, fract(atan(be.y, be.x) / 6.2832 * 3.0 + r * 1.2)));  // pinwheels
		c = base * (0.16 + 0.95 * z * clamp(0.62 + 0.55 * dot(be, vec2(-0.55, 0.85)) / 0.65, 0.0, 1.2));
		c *= smoothstep(0.0, 0.10, sqrt(second) - r) * 0.6 + 0.4;
		vec2 hl = be - vec2(-0.16, 0.20);
		c += vec3(1.0, 0.95, 0.90) * smoothstep(0.13, 0.04, length(hl)) * (kd == 4.0 ? 0.12 : 0.50);
	}
	// light through the glass: dark to its edges, a bright rim, the window and the lamp on it
	float fr = 1.0 - n.z;
	c *= 1.0 - 0.55 * fr;
	c *= 0.72 + 0.35 * smoothstep(-0.5, 0.5, op.y / H);
	vec3 behind = vec3(0.16, 0.055, 0.075) * (0.7 + 0.8 * fr);
	c = mix(behind, c, in_);
	c += vec3(0.85, 0.95, 1.0) * (0.34 * smoothstep(0.70, 0.96, fr) * smoothstep(1.02, 0.96, fr) + 0.022);
	vec2 w = vec2(n.x + 0.52, op.y / H - 0.06);
	float bar = smoothstep(0.085, 0.070, abs(w.x)) * smoothstep(0.36, 0.34, abs(w.y)) * (1.0 - 0.8 * step(abs(w.y), 0.012));
	if (globe > 0.5) bar = smoothstep(0.20, 0.17, length(vec2(n.x + 0.45, n.y - 0.45) * vec2(1.0, 1.4)));
	c += vec3(1.0, 0.96, 0.90) * bar * 0.30;
	c += vec3(1.0, 0.70, 0.60) * smoothstep(0.03, 0.0, abs(n.x - 0.80)) * 0.14 * (1.0 - globe);
	if (globe < 0.5 && op.y > H * 0.43) c = mix(c, vec3(0.45, 0.32, 0.30), 0.35);
	if (drive > 0.0) {                                                    // in the dark every jar is a lamp, lit through from below, one after another
		float wave = 0.55 + 0.45 * sin(clock * 2.2 + heat_t * 0.9 - cu.z * 40.0);
		vec3 own = globe > 0.5 ? vec3(1.0, 0.35, 0.55) : hue(cu.z * 7.0);
		vec3 lit = (c * 1.5 + own * 0.20 + vec3(0.03)) * mix(1.25, 0.55, smoothstep(-0.5, 0.5, op.y / H)) * (0.60 + 0.65 * wave + 0.30 * beat);
		c = mix(c, lit * in_ + (own * 0.10 + 0.25 * vec3(0.85, 0.75, 1.0) * smoothstep(0.70, 0.96, fr)) * (1.0 - in_), drive);
	}
	c *= 0.74 + 0.10 * drive * beat + 0.5 * jump;
	c *= mix(vec3(1.0), vec3(1.0, 0.5, 0.45), mood.x * 0.4);
	ALBEDO = shown(c);
}
