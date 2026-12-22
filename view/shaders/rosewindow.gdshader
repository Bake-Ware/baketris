shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
uniform int shape = 0;     // 0 the rose, 1 a lancet
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p), a = atan(p.y, p.x);
	float mask, lead, idn;
	vec3 c;
	if (shape == 0) {
		mask = smoothstep(1.0, 0.985, r);
		float n = r < 0.30 ? 8.0 : r < 0.66 ? 16.0 : 24.0;
		float seg = a / 6.2832 * n;
		idn = hash21(vec2(floor(seg + 64.0), n));
		lead = smoothstep(0.10, 0.04, (0.5 - abs(fract(seg) - 0.5)) * r * 6.2832 / n * 4.0);
		lead = max(lead, smoothstep(0.02, 0.008, min(abs(r - 0.30), min(abs(r - 0.66), abs(r - 0.96)))));
		float pet = smoothstep(0.02, 0.0, abs(length(vec2(fract(seg) - 0.5, (r - 0.48) * 2.6)) - 0.36) - 0.02);
		lead = max(lead, pet * step(0.30, r) * step(r, 0.66));
		c = 0.5 + 0.5 * cos(6.2832 * (idn * 0.9 + r * 0.6 + clock * 0.02 + vec3(0.0, 0.33, 0.67)));
	} else {
		float y = UV.y;
		float w = y > 0.22 ? 1.0 : sqrt(max(0.0, 1.0 - pow((0.22 - y) / 0.22, 2.0)));
		mask = smoothstep(w, w - 0.04, abs(p.x));
		vec2 q = vec2(p.x * 2.0, UV.y * 14.0);
		vec2 id = floor(q);
		idn = hash21(id + 3.0);
		vec2 f = abs(fract(q) - 0.5);
		lead = smoothstep(0.44, 0.48, max(f.x, f.y)) + smoothstep(0.04, 0.02, abs(f.x + f.y - 0.5));
		c = 0.5 + 0.5 * cos(6.2832 * (idn + vec3(0.0, 0.33, 0.67)));
		c = mix(c, vec3(0.15, 0.30, 0.95), 0.35);
	}
	c = mix(c, c * vec3(1.3, 0.75, 0.55), heat / 3.0);
	ALBEDO = c * c * mask * (1.0 - clamp(lead, 0.0, 1.0)) * (0.75 + 0.28 * heat + 0.22 * beat * heat * 0.4) * (0.8 + 0.2 * sin(clock + idn * 30.0));
	ALBEDO = shown(ALBEDO);
}
