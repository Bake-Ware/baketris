// A banked OVERDRIVE in the hold slot: electric arcs over and around the held piece, and a glow, in
// the theme's hot colour (white at the arcs' cores). Drawn over the piece and laid on (not added:
// added light is lost on a light theme's paper), so it reads on any theme, light or dark. The arcs
// jump to new paths a dozen times a second, a few at a time.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "common.gdshaderinc"

uniform vec4 col : source_color = vec4(1.0, 0.45, 0.1, 1.0);
uniform float k = 1.0;            // how much of it (fades in and out)
uniform float seed = 0.0;
uniform float core_k = 1.0;       // the arcs' white cores (0: a theme in ink on paper, its arcs all ink)
uniform vec2 half_size = vec2(2.2, 1.7);   // the quad's half extents (units), for round shapes

// a bolt along u (-1..1 across the quad), jagged across v; its brightness at p
float bolt(vec2 p, float s, float len) {
	float off = (vnoise(vec2(p.x * 3.2 + s * 7.1, s)) - 0.5) * 0.55
		+ (vnoise(vec2(p.x * 9.0 + s * 3.3, s + 4.0)) - 0.5) * 0.22
		+ (vnoise(vec2(p.x * 23.0 + s, s + 9.0)) - 0.5) * 0.07;
	float d = abs(p.y - off);
	float ends = smoothstep(len, len * 0.7, abs(p.x));
	return ends * (0.010 / (d + 0.010) * 0.55 + exp(-d * 34.0));
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;                       // -1..1
	vec2 w = q * half_size;                          // in units
	float r = length(w / half_size);
	float t = clock + seed * 13.0;
	float epoch = floor(t * 12.0);
	float a = 0.0;
	// three bolts across the piece, at new angles every epoch, not all of them every time
	for (int i = 0; i < 3; i++) {
		float s = hash21(vec2(epoch + float(i) * 17.0, seed + float(i)));
		if (s > 0.78) continue;
		float ang = s * 6.2832;
		vec2 p = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * (w / half_size.y);
		a += bolt(p, s * 91.0 + float(i), 0.95 + 0.35 * hash21(vec2(s, 3.0)));
	}
	// and one round it: a jagged ring that crackles part of the way round
	float ang = atan(w.y, w.x);
	float s2 = hash21(vec2(epoch, seed + 40.0));
	float ring = 0.80 + (vnoise(vec2(ang * 3.0 + s2 * 50.0, s2)) - 0.5) * 0.18 + (vnoise(vec2(ang * 11.0, s2 * 7.0)) - 0.5) * 0.06;
	float span = smoothstep(0.2, 0.6, sin(ang * 1.0 + s2 * 6.2832) * 0.5 + 0.5);
	float dr = abs(r - ring);
	a += span * (0.006 / (dr + 0.006) * 0.4 + exp(-dr * 60.0) * 0.9);
	// the glow: round the piece, breathing and flickering
	float flick = 0.75 + 0.25 * hash21(vec2(floor(t * 30.0), seed));
	float glow = exp(-r * r * 2.4) * (0.22 + 0.06 * sin(t * 9.0)) * flick;
	float edge = smoothstep(1.0, 0.82, max(abs(q.x), abs(q.y)));   // nothing reaches the quad's edge
	float core = clamp(pow(clamp(a, 0.0, 2.0), 3.0) * 0.3, 0.0, 0.85);
	ALBEDO = mix(col.rgb, vec3(1.0), core * core_k);
	ALPHA = clamp(glow * 1.1 + a * 0.95, 0.0, 1.0) * k * edge;
}
