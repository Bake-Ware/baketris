shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float T = clock * 0.5 + heat_t * 0.5;
	vec2 g = floor(q * 100.0) / 100.0;                     // its pixels
	float hor = -0.02;
	if (g.y > hor) {
		float b = floor((g.y - hor) * 34.0) / 34.0;        // the sky, a colour a line or two
		c = mix(vec3(1.0, 0.45, 0.18), vec3(0.62, 0.10, 0.36), smoothstep(0.0, 0.35, b));
		c = mix(c, vec3(0.10, 0.04, 0.34), smoothstep(0.25, 0.95, b));
		vec2 s = g - vec2(0.62, 0.22);
		float r = length(s);
		float stripe = step(0.35, fract(s.y * 26.0 + 0.5)) + step(0.02, s.y);
		if (r < 0.24 && stripe > 0.5) c = mix(vec3(1.0, 0.86, 0.36), vec3(1.0, 0.40, 0.30), clamp(0.5 - s.y * 2.4, 0.0, 1.0));
		for (int i = 0; i < 4; i++) {                       // clouds, four depths
			float fi = float(i), sp = 0.02 + 0.03 * fi * fi;
			vec2 cq = vec2(g.x + T * sp + fi * 3.7, g.y);
			float top = 0.06 + fi * 0.0;
			float base = hor + 0.52 - fi * 0.13;
			float puff = ifbm(floor(vec2(cq.x * (5.0 - fi * 0.6), cq.y * 9.0) * 20.0) / 20.0 + fi * 9.0);
			float w = smoothstep(0.16, 0.0, abs(g.y - base));
			float d = puff * w;
			if (d > 0.36) c = mix(mix(vec3(0.46, 0.12, 0.40), vec3(0.92, 0.42, 0.42), fi / 3.0), vec3(1.0, 0.86, 0.66), step(0.46, d) * 0.8);
		}
	} else {
		// the world under it, turned and laid flat a line at a time
		float ln = hor - g.y + 0.012;
		float z = 0.22 / ln;
		float wav = sin(g.y * 90.0 + clock * 3.0) * 0.004 * (1.0 + heat);
		vec2 w = vec2((g.x + wav) * z, z) * 2.2;
		float an = sin(T * 0.13) * 0.8;
		w = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * w + vec2(0.0, T * 1.6);
		vec2 wg = floor(w * 9.0) / 9.0;
		float land = ifbm(wg * 0.55 + 40.0);
		float tile = mod(floor(w.x * 4.5) + floor(w.y * 4.5), 2.0);
		c = mix(vec3(0.05, 0.16, 0.50), vec3(0.08, 0.26, 0.62), tile);
		c += vec3(0.5, 0.35, 0.3) * step(0.80, ihash(floor(w * 9.0) + floor(clock * 3.0))) * 0.15;
		if (land > 0.50) c = vec3(0.86, 0.70, 0.36);
		if (land > 0.54) c = mix(vec3(0.10, 0.44, 0.16), vec3(0.14, 0.54, 0.20), tile);
		if (land > 0.66) c = mix(vec3(0.34, 0.26, 0.20), vec3(0.46, 0.36, 0.26), tile);
		if (land > 0.74) c = vec3(0.9, 0.92, 1.0);
		float fog = smoothstep(0.22, 0.0, ln);
		c = mix(c, vec3(1.0, 0.48, 0.26), floor(fog * 8.0) / 8.0);
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
