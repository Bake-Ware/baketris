shader_type sky;
#include "shown.gdshaderinc"
global uniform float clock;
global uniform float heat_t;
global uniform float heat;
void sky() {
	vec3 d = EYEDIR;
	float u = clamp(d.y * 1.3 + 0.35, 0.0, 1.0);
	vec3 a = mix(vec3(1.0, 0.80, 0.58), vec3(1.0, 0.55, 0.40), heat / 3.0);
	vec3 b = mix(vec3(0.42, 0.74, 0.92), vec3(0.70, 0.42, 0.82), heat / 3.0);
	float ang = atan(d.x, -d.z + 0.0001);
	float rays = 0.5 + 0.5 * sin(ang * 22.0 + (clock * 0.05 + heat_t * 0.12));
	vec3 col = mix(a, b, smoothstep(0.0, 1.0, u));
	col = mix(col, vec3(1.0, 0.95, 0.85), smoothstep(0.35, 0.65, rays) * (0.10 + 0.06 * heat));
	COLOR = col * 0.82;
	COLOR = shown(COLOR);
}
