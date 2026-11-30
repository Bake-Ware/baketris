shader_type sky;
uniform vec3 top : source_color = vec3(0.02, 0.02, 0.05);
uniform vec3 mid : source_color = vec3(0.05, 0.02, 0.08);
uniform vec3 low : source_color = vec3(0.01);
global uniform float heat;
void sky() {
	float y = EYEDIR.y;
	COLOR = mix(mix(mid, top, smoothstep(0.0, 0.5, y)), low, smoothstep(0.0, -0.4, y)) * (1.0 + 0.25 * heat);
}
