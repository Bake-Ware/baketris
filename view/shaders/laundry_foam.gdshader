shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "laundry.gdshaderinc"
uniform float high = 0.0;
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy; }
float top_(float x) { return high * (0.72 + 0.55 * vnoise(vec2(x * 0.22 + 3.0, clock * 0.10)) + 0.25 * vnoise(vec2(x * 0.7, clock * 0.2 + 9.0))); }
void fragment() {                 // foam: round upon round, the small ones before the big ones
	vec2 p = wp + vec2(0.0, 2.4);
	if (p.y > top_(wp.x) + 1.3) discard;
	vec3 c = vec3(-1.0);
	for (int k = 0; k < 2 && c.x < 0.0; k++) {
		float sz = k == 0 ? 0.62 : 1.25;
		vec2 sh = vec2(float(k) * 0.37, -clock * 0.05), g = p / sz + sh, id = floor(g), bl = vec2(0.0);
		float best = 9.0, bh = 0.0;
		for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
			vec2 n = id + vec2(float(i), float(j));
			float h = hash21(n + float(k) * 31.0 + 50.0), h2 = hash21(n.yx + 85.0);
			vec2 at = n + 0.5 + (vec2(h, h2) - 0.5) * 0.7, wat = (at - sh) * sz;
			if (wat.y > top_(wat.x) * (k == 0 ? 0.97 : 1.0) || (k == 0 && h2 < 0.45)) continue;
			float r = (0.52 + 0.30 * h) * (1.0 + 0.05 * sin(clock * 2.0 + h * 40.0));
			vec2 l = (g - at) / r;
			float d = dot(l, l);
			if (d < 1.0 && (d - 1.0) * r < best) { best = (d - 1.0) * r; bl = l; bh = h; }
		}
		if (best < 8.0) {
			vec3 n = vec3(bl, sqrt(max(1.0 - dot(bl, bl), 0.0)));
			float li = clamp(dot(n, vec3(-0.40, 0.75, 0.53)), 0.0, 1.0);
			c = mix(vec3(0.16, 0.30, 0.46), vec3(0.92, 0.98, 1.0), li) * (k == 0 ? 1.0 : 0.80);
			c += (cos(6.28318 * (bh + n.z * 1.4 + vec3(0.0, 0.33, 0.67)))) * 0.09 * (1.0 - n.z);
			c += smoothstep(0.975, 0.99, dot(n, normalize(vec3(-0.45, 0.6, 0.7)))) * 0.4;
			c = mix(c, c * (lc_hue(clock * 0.15 + wp.x * 0.03) + 0.35), drive_ * 0.5);
		}
	}
	if (c.x < 0.0) {
		if (p.y > top_(wp.x) * 0.9) discard;
		c = vec3(0.24, 0.38, 0.52);
	}
	ALBEDO = shown(max(c, 0.0) * (0.60 + 0.40 * smoothstep(-0.5, 3.5, p.y)));
}
