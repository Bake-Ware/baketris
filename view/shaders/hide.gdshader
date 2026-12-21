shader_type spatial;
render_mode fog_disabled;
#include "common.gdshaderinc"
// a monster's hide: plates and cracks, lit from inside where it is angry
uniform vec3 col : source_color = vec3(0.10, 0.12, 0.10);
uniform vec3 glow : source_color = vec3(0.2, 1.0, 0.8);
uniform float power = 0.6;
varying vec3 op;
varying vec3 wn;
void vertex() {
	op = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
	VERTEX += NORMAL * (inoise(VERTEX.xy * 5.0 + 3.0) + inoise(VERTEX.yz * 5.0) - 1.0) * 0.06;
}
void fragment() {
	vec2 u = op.xy * 1.1 + op.zz * 0.6;
	vec2 i = floor(u), f = fract(u);
	float a = 9.0, b = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = vec2(float(x), float(y));
		float d = length(c + vec2(ihash(i + c), ihash(i + c + 31.0)) - f);
		if (d < a) { b = a; a = d; } else if (d < b) b = d;
	}
	float cr = smoothstep(0.10, 0.0, b - a);
	float l = 0.5 + 0.5 * inoise(op.xy * 3.0);
	ALBEDO = col * (0.5 + 0.8 * a) * l;
	ROUGHNESS = 0.55;
	float pulse = 0.5 + 0.5 * sin(op.y * 0.6 - (clock * 2.0 + heat_t * 2.0));
	float fr = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	EMISSION = glow * cr * power * (0.15 + 0.35 * heat * pulse + 0.35 * beat * heat * 0.4) + vec3(0.9, 0.35, 0.12) * fr * 0.75;
}
