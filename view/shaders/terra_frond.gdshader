shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
uniform float drive = 0.0;
uniform float blow = 0.0;         // a blast bends them, away from the well
uniform int kind = 0;             // 0 a fern's frond, 1 a rosette of broad leaves with bright veins
uniform vec3 mist : source_color = vec3(0.16, 0.38, 0.28);
varying flat vec4 inst;           // x how long, y how it leans (-1..1), z a seed, w its colour
varying vec2 luv;
varying float along;
varying vec3 wp;
varying float lam;
varying flat float no;
// tuft's leaves (UV along and across, UV2.x which), put along an arching stem, or round a middle.
vec2 stem(float u, float l, float b) {        // a stem that bends more and more
	float a = b * u * (0.45 + 0.55 * u);
	return vec2(sin(a), cos(a)) * l * u * (1.0 - 0.10 * abs(b) * u);
}
void vertex() {
	inst = INSTANCE_CUSTOM;
	float i = UV2.x, sd = inst.z * 40.0;
	no = i;
	luv = UV;
	vec3 at = MODEL_MATRIX[3].xyz;
	float side = at.x < 0.0 ? -1.0 : 1.0;
	float wind = sin(clock * 0.9 + heat_t * 0.35 + sd + at.x * 0.3) * 0.07 + sin(clock * 2.3 + sd * 3.0) * 0.02 + side * blow * (0.75 + 0.25 * sin(clock * 38.0 + sd));
	vec3 v;
	float u = UV.x, x = UV.y;
	if (kind == 0) {
		float l = inst.x, b = inst.y * 1.7 + wind;
		float p = floor(i * 0.5), sg = mod(i, 2.0) * 2.0 - 1.0;
		if (i > 33.5) {                              // the stem itself, in two
			float t = (u + i - 34.0) * 0.5;
			vec2 q = stem(t, l, b), d = normalize(stem(t + 0.02, l, b) - stem(t - 0.02, l, b));
			v = vec3(q + vec2(-d.y, d.x) * x * 0.045 * (1.3 - t), 0.0);
			along = t;
		} else {
			float t = 0.12 + 0.88 * (p + 0.5 * (sg * 0.25 + 0.5)) / 17.0;
			vec2 q = stem(t, l, b), d = normalize(stem(t + 0.02, l, b) - stem(t - 0.02, l, b));
			vec2 sdw = vec2(-d.y, d.x) * sg;
			vec2 dir = normalize(sdw + d * (0.35 + 0.8 * t));
			float ll = l * 0.27 * sin(3.1416 * (0.16 + 0.80 * t)) + 0.05;
			float w = ll * 0.17 * sin(3.1416 * pow(clamp(u, 0.0, 1.0), 0.6));
			// its edge is cut in, as a fern's is
			w *= 0.80 + 0.20 * abs(sin(u * 22.0));
			v = vec3(q + dir * ll * u + vec2(-dir.y, dir.x) * (w * x) - vec2(0.0, 0.18 * ll * u * u), 0.10 * sg * u * ll + 0.02 * p);
			along = t;
		}
		lam = 0.55 + 0.45 * clamp(0.5 + 0.5 * x * (mod(i, 2.0) * 2.0 - 1.0) + 0.2, 0.0, 1.0);
	} else {
		float az = i * 2.39996 + sd, t = sqrt((i + 0.6) / 12.0);
		float l = inst.x * (0.45 + 0.55 * t);
		if (i > 11.5) l = 0.0;
		float tilt = mix(1.15, 0.15, t) + wind * 0.8;
		vec3 r = vec3(cos(az), sin(az), 0.0), s = vec3(-sin(az), cos(az), 0.0);
		float w = l * 0.36 * sin(3.1416 * pow(clamp(u, 0.0, 1.0), 0.72));
		v = r * l * u * cos(tilt) + vec3(0.0, 0.0, 1.0) * (l * u * sin(tilt) * 0.9 - 0.45 * l * u * u + 0.3 * w * x * x) + s * w * x;
		v.y = v.y * 0.62 + v.z * 0.55;
		along = t;
		lam = clamp(0.55 + 0.40 * r.y * (1.0 - u) + 0.25 * x * s.y, 0.0, 1.0);
	}
	VERTEX = v;
	wp = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
}
void fragment() {
	float v = abs(luv.y);
	vec3 c, g;
	if (kind == 0) {
		vec3 lo = mix(vec3(0.008, 0.070, 0.026), vec3(0.030, 0.080, 0.012), inst.w), hi = mix(vec3(0.075, 0.42, 0.095), vec3(0.42, 0.60, 0.060), inst.w * inst.w);
		c = mix(lo, hi, clamp(0.02 + 0.80 * along * along + 0.34 * luv.x, 0.0, 1.0)) * (0.35 + 0.95 * lam) * (0.60 + 0.65 * fract(inst.z * 7.0));
		c += vec3(0.45, 0.55, 0.10) * smoothstep(0.55, 1.0, along) * smoothstep(0.3, 1.0, luv.x) * lam * 0.35;                    // the light comes through its tips
		c *= 1.0 - 0.35 * smoothstep(0.25, 0.0, v) * step(no, 33.5);
		if (no > 33.5) c = mix(vec3(0.16, 0.10, 0.03), vec3(0.34, 0.42, 0.10), along);
		g = mix(vec3(0.04, 0.80, 0.70), vec3(0.45, 1.0, 0.20), inst.w);
	} else {
		vec3 vein = mix(vec3(1.0, 0.42, 0.55), vec3(0.96, 0.92, 0.78), step(0.5, inst.w));
		c = mix(vec3(0.03, 0.20, 0.07), vec3(0.16, 0.50, 0.14), luv.x) * (0.45 + 0.9 * lam);
		float net = smoothstep(0.12, 0.04, v) + smoothstep(0.13, 0.05, abs(fract(luv.x * 4.0 - v * 1.3) - 0.5)) * 0.7 * step(v, 0.85);
		c = mix(c, vein * (0.45 + 0.65 * lam), clamp(net, 0.0, 1.0) * 0.85);
		g = vein * (0.3 + net);
	}
	float w = pow(0.5001 + 0.5 * sin(length(wp.xy - vec2(0.0, 6.0)) * 0.55 - (clock * 2.6 + heat_t * 0.9)), 5.0);
	vec3 night = c * vec3(0.05, 0.12, 0.17) + g * (0.12 + 1.15 * w) * (0.35 + 0.65 * smoothstep(0.35, 1.0, max(v, luv.x)));
	c = mix(c, night, drive * 0.94);
	float far = smoothstep(-8.0, -24.0, wp.z);
	c = mix(c, mix(lin(mist), vec3(0.01, 0.10, 0.12), drive), far * 0.80);
	c *= 1.0 + 0.06 * heat + 0.25 * blow;
	ALBEDO = shown(c);
}
