shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
uniform float drive = 0.0;
uniform float shook = 0.0;
varying vec3 wp;
varying float deep;               // how far under the moss
// What it all grows in, cut through by the glass: humus with roots, a tunnel with ants in it, gravel, charcoal, sand.
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	deep = UV.y;
}
vec4 stones(vec2 p) {             // xy which way it leans, z how far in, w its number
	vec2 i = floor(p), f = p - i;
	float a = 9.0, b = 9.0, id = 0.0; vec2 av = vec2(0.0);
	vec2 o0 = floor(f - 0.5);
	for (int k = 0; k < 4; k++) {
		vec2 o = o0 + vec2(float(k & 1), float(k >> 1));
		float h = ihash(i + o);
		vec2 e = f - (o + 0.5 + 0.27 * vec2(sin(h * 40.0), cos(h * 71.0)));
		float d = dot(e, e);
		if (d < a) { b = a; a = d; av = e; id = h; } else b = min(b, d);
	}
	return vec4(av, sqrt(b) - sqrt(a), id);
}
void fragment() {
	vec2 p = wp.xy;
	float d = deep + (vnoise(p * 0.7) - 0.5) * 0.7;
	float px = fwidth(p.x) + fwidth(p.y);
	// humus
	float n = vnoise(p * 3.0) * 0.5 + vnoise(p * 9.0) * 0.3 + vnoise(p * 23.0) * 0.2;
	vec3 c = mix(vec3(0.030, 0.016, 0.010), vec3(0.20, 0.105, 0.050), n);
	vec4 s = stones(p * 2.1);
	if (s.w > 0.80) c = mix(c, mix(vec3(0.24, 0.17, 0.11), vec3(0.52, 0.40, 0.26), 0.5 - s.y + s.x * -0.5), smoothstep(0.10, 0.20, s.z));       // a stone in it
	float root = abs(vnoise(vec2(p.x * 1.3 + p.y * 0.4, p.y * 0.35) + 4.0) - 0.5) + 0.02 * deep;
	c = mix(c, vec3(0.62, 0.52, 0.34) * (0.7 + 0.5 * n), smoothstep(0.030, 0.012, root) * smoothstep(2.6, 0.4, deep));
	// the ants' way
	float ty = 1.15 + 0.42 * sin(p.x * 0.55) + 0.20 * sin(p.x * 1.37 + 1.0);
	float td = abs(deep - ty);
	c = mix(c, vec3(0.016, 0.008, 0.005), smoothstep(0.24, 0.17, td));
	float along = p.x * 1.15 - (clock * 0.55 + heat_t * 0.35) * (p.x < 0.0 ? 1.0 : -1.0), ai = floor(along);
	vec2 q = vec2((along - ai - 0.5) / 1.15, deep - ty - 0.08);
	if (ihash(vec2(ai, 5.0)) > 0.35) {
		float b = min(min(length((q - vec2(0.09, 0.0)) * vec2(1.0, 1.15)) - 0.042, length(q) - 0.030), length((q + vec2(0.11, 0.0)) * vec2(0.8, 1.2)) - 0.055);
		float lg = max(abs(abs(q.x * 1.6 + q.y * sin(along * 30.0)) - 0.06) - 0.008, q.y - 0.10);
		c = mix(c, vec3(0.62, 0.22, 0.07), smoothstep(px * 0.6, -px * 0.6, min(b, lg + step(0.10, abs(q.y)) * 1.0)));
	}
	// gravel
	vec4 g = stones(p * vec2(1.75, 2.1) + 9.0);
	vec3 gc = g.w < 0.3 ? vec3(0.56, 0.50, 0.42) : g.w < 0.55 ? vec3(0.36, 0.40, 0.40) : g.w < 0.8 ? vec3(0.62, 0.42, 0.28) : vec3(0.72, 0.70, 0.62);
	vec3 gv = gc * (0.45 + 0.75 * clamp(0.55 + g.y * 1.1 - g.x * 0.6, 0.0, 1.0)) * (0.8 + 0.3 * n) * smoothstep(0.02, 0.16, g.z);
	gv += vec3(1.0) * smoothstep(0.12, 0.03, length(g.xy - vec2(-0.10, 0.16))) * 0.28;
	c = mix(c, gv, smoothstep(2.35, 2.50, d));
	vec4 k = stones(p * 4.2 + 3.0);
	c = mix(c, vec3(0.045, 0.047, 0.055) * (0.5 + 2.6 * step(0.1, k.y - k.x)) * smoothstep(0.0, 0.12, k.z), smoothstep(3.65, 3.72, d));
	c = mix(c, vec3(0.70, 0.56, 0.34) * (0.70 + 0.30 * vnoise(p * 30.0)) * (0.92 + 0.10 * sin((p.y + 0.2 * sin(p.x)) * 16.0)), smoothstep(4.35, 4.42, d));
	c *= mix(0.35, 1.0, smoothstep(0.0, 0.35, deep)) * (0.80 + 0.12 * heat * 0.5);          // dark under the edge of the moss
	c = mix(c, c * vec3(0.10, 0.24, 0.30) + vec3(0.05, 0.95, 0.70) * smoothstep(0.035, 0.010, root) * smoothstep(3.0, 0.2, deep) * (0.35 + 0.65 * beat), drive * 0.9);
	ALBEDO = shown(c);
}
