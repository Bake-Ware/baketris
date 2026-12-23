shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// a leak: goo (or steam) under pressure out of a joint, from the quad's left end to its right
uniform float power = 0.0;
uniform vec3 col : source_color = vec3(0.3, 0.95, 0.2);
uniform float soft = 0.0;
void fragment() {
	float u = UV.x, w = (UV.y - 0.5) * 2.0;
	w += 0.55 * u * u * (1.0 - soft);                        // it falls
	float wide = 0.05 + (0.30 + 0.5 * soft) * pow(u, 0.7);
	float t = clock * 5.0;
	float n = vnoise(vec2(u * 7.0 - t * 1.7, w / wide * 2.2)) * 0.6 + 0.4 * vnoise(vec2(u * 19.0 - t * 3.0, w / wide * 5.0));
	float a = smoothstep(1.0, 0.0, abs(w) / wide) * smoothstep(0.25 + 0.55 * u, 0.55 + 0.45 * u, n + 0.25 * (1.0 - u) - 0.45 * abs(w) / wide) * smoothstep(power * 1.1, power * 0.8, u);
	ALBEDO = shown(lin(col) * lin(col) * (0.5 + 0.9 * n) + vec3(0.25) * smoothstep(0.7, 0.85, n));
	ALPHA = a * mix(0.95, 0.35, soft) * step(0.01, power);
}
