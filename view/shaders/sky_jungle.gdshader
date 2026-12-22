shader_type sky;
#include "shown.gdshaderinc"
global uniform float heat;
void sky() {
	vec2 p = EYEDIR.xy / (abs(EYEDIR.z) + 0.2);
	float u = clamp(p.y * 0.8 + 0.4, 0.0, 1.0);
	vec3 col = mix(vec3(0.10, 0.13, 0.06), mix(vec3(0.42, 0.46, 0.25), vec3(0.75, 0.36, 0.12), heat / 3.0), u);
	float g = smoothstep(1.2, 0.0, length(p - vec2(-0.7, 0.9)));
	col += mix(vec3(0.6, 0.6, 0.3), vec3(1.0, 0.5, 0.15), heat / 3.0) * g * 0.5;
	COLOR = col * 0.6;
	COLOR = shown(COLOR);
}
