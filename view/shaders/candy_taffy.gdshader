shader_type spatial;
render_mode cull_disabled, fog_disabled, unshaded, shadows_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// The taffy puller: a rope of striped sugar laid round three pins, two of which go round; it is drawn out, folded, drawn out again.
// Its quad is 7 x 7 about the still pin. ang: how far the arms have gone.
uniform float ang = 0.0;
uniform float drive = 0.0;
const vec3 T1 = vec3(0.86, 0.09, 0.30);
const vec3 T2 = vec3(0.88, 0.72, 0.64);
vec4 rope(vec2 p, vec2 a, vec2 b, float ra, float rb, float sag, float sh) {      // colour, and how deep in it
	vec2 d = b - a;
	float l = length(d);
	vec2 u = d / max(l, 0.001), n = vec2(-u.y, u.x);
	float t = clamp(dot(p - a, u) / l, 0.0, 1.0);
	float y = dot(p - a, n) - 0.0;
	vec2 on_ = a + d * t + vec2(0.0, -sag * 4.0 * t * (1.0 - t));
	float w = mix(ra, rb, t) * (1.0 - 0.45 * sin(t * 3.1416) * clamp(l / 3.6, 0.0, 1.0));
	float r = length(p - on_);
	if (r > w) return vec4(0.0);
	float across = dot(p - on_, n) / w;
	float z = sqrt(max(1.0 - r * r / (w * w), 0.0));
	float s = across * 1.6 + 0.30 * sin(t * l * 2.2 + sh + ang) + 0.2;                    // drawn out: its stripes run with it
	float st = smoothstep(0.30, 0.38, abs(fract(s) - 0.5) * 1.6);
	vec3 c = mix(T2, T1, st) * (0.35 + 0.75 * z);
	c *= 0.92 + 0.16 * sin(across * 34.0);
	c += vec3(1.0, 0.95, 0.95) * smoothstep(0.16, 0.05, abs(across - 0.40)) * 0.30 * smoothstep(0.0, 0.2, z);
	return vec4(c, z + 0.001);
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(7.0, -7.0);
	vec2 a = vec2(0.0, 0.0);
	vec2 b = vec2(cos(ang), sin(ang)) * 2.45;
	vec2 e = -vec2(cos(ang), sin(ang)) * 2.45;
	float str = 0.5 + 0.5 * sin(ang * 2.0);
	vec4 r1 = rope(p, a + vec2(0.0, 0.18), b, 0.34, 0.50, 0.10 + 0.16 * str, 0.0);
	vec4 r2 = rope(p, a - vec2(0.0, 0.18), e, 0.34, 0.50, 0.10 + 0.16 * (1.0 - str), 2.0);
	vec4 r3 = rope(p, b, e, 0.36, 0.36, 0.55, 4.0);
	vec4 c = vec4(0.0);
	if (r3.a > 0.0) c = r3;
	if (r1.a > 0.0) c = r1;
	if (r2.a > 0.0 && r2.a > r1.a * 0.7) c = r2;
	if (c.a <= 0.0) discard;
	for (int i = 0; i < 3; i++) {                                                // the pins' ends
		vec2 q = p - (i == 0 ? a : i == 1 ? b : e);
		float r = length(q);
		if (r < 0.24) c.rgb = vec3(0.50, 0.47, 0.46) * (0.55 + 0.9 * smoothstep(0.25, 0.0, length(q - vec2(-0.07, 0.08))));
	}
	ALBEDO = shown(c.rgb * (0.74 + 0.3 * drive * beat));
}
