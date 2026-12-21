shader_type spatial;
render_mode unshaded, shadows_disabled;
global uniform float clock;
// two tones and a line where it turns away
uniform vec3 col : source_color = vec3(0.5, 0.8, 0.4);
uniform vec3 shade : source_color = vec3(0.2, 0.4, 0.4);
uniform float line = 0.32;
uniform float sway = 0.0;
varying vec3 wn;
void vertex() {
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	VERTEX.x += sin(clock * 2.0 + MODEL_MATRIX[3].x) * sway * VERTEX.y;
}
void fragment() {
	float l = dot(normalize(wn), normalize(vec3(-0.5, 0.7, 0.5)));
	vec3 k = l > 0.62 ? mix(col, vec3(1.0, 1.0, 0.85), 0.22) : l > 0.12 ? col : shade;
	float e = dot(normalize(NORMAL), normalize(VIEW));
	ALBEDO = e < line ? shade * 0.16 : k;
}
