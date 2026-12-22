shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float T = floor((clock * 4.0 + heat_t * 5.0)) / 4.0;
	vec2 g = floor(q * 100.0);
	float y = g.y, s = 1.0;
	// a sun over hills, clouds, a paper plane: drawn in three inks
	vec2 su = g - vec2(104.0, 58.0);
	float r = length(su);
	if (r < 13.0) s = 0.66;
	if (r > 16.0 && r < 22.0 && mod(floor(atan(su.y, su.x) * 2.55 + T * 0.8), 2.0) < 1.0) s = 0.66;
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		vec2 cp = g - vec2(mod(-T * (2.0 + fi * 1.5) + fi * 97.0 + 1000.0, 380.0) - 190.0, 70.0 - fi * 19.0);
		float cl = min(min(length(cp * vec2(1.0, 1.3)) - 8.0, length((cp - vec2(9.0, -2.0)) * vec2(1.0, 1.4)) - 6.0), length((cp + vec2(10.0, 2.0)) * vec2(1.0, 1.4)) - 6.5);
		if (cl < 0.0 && cp.y > -6.0) s = cl > -1.6 || cp.y < -4.5 ? 0.34 : 1.0;
	}
	float x1 = g.x + T * 1.0, x2 = g.x + T * 3.0;
	float h1 = floor(-18.0 + 12.0 * sin(x1 * 0.045) + 6.0 * sin(x1 * 0.11 + 1.0));
	if (y < h1) s = y > h1 - 2.0 ? 0.34 : mod(g.x + y, 4.0) < 1.0 ? 0.66 : 1.0;
	float h2 = floor(-48.0 + 8.0 * sin(x2 * 0.05 + 2.0) + 4.0 * sin(x2 * 0.13));
	if (y < h2) s = y > h2 - 2.0 ? 0.0 : mod(g.x - y + 400.0, 3.0) < 1.0 ? 0.34 : 0.66;
	float id = floor(x2 / 22.0);                             // trees on the near hill
	vec2 tp = vec2(mod(x2, 22.0) - 11.0, y - floor(-48.0 + 8.0 * sin((id * 22.0 + 11.0) * 0.05 + 2.0) + 4.0 * sin((id * 22.0 + 11.0) * 0.13)));
	if (ihash(vec2(id, 2.0)) > 0.35) {
		if (length(tp - vec2(0.0, 13.0)) < 6.5) s = length(tp - vec2(-1.5, 14.5)) < 3.5 ? 0.66 : length(tp - vec2(0.0, 13.0)) > 5.0 ? 0.0 : 0.34;
		if (abs(tp.x) < 1.2 && tp.y > 0.0 && tp.y < 8.0) s = 0.0;
	}
	vec2 pl = g - vec2(-100.0 + 8.0 * sin(T * 0.7), 18.0 + 5.0 * sin(T * 1.1));
	if (pl.x > -12.0 && pl.x < 12.0 && abs(pl.y - pl.x * 0.1) < (12.0 - pl.x) * 0.28) s = abs(pl.y - pl.x * 0.1) < 1.0 ? 0.0 : pl.y < pl.x * 0.1 ? 0.34 : 0.66;
	if (heat > 1.5 && mod(floor(y / 4.0) + floor(T * 3.0), 6.0) < 1.0 && s > 0.9) s = 0.66;
	c = vec3(pow(s, 2.2));
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
