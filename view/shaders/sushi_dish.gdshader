shader_type spatial;
render_mode cull_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// what goes by on the belt and on the water: UV2.x the part it is of (0 its dish, 1 rice, 2 what lies on it, 3 its belt of nori, 4 a boat, 5 a leaf),
// INSTANCE_CUSTOM: which kind, where along the way, a seed, how far it bobs
global uniform vec4 gust;
uniform float len = 52.0;
uniform float speed = 0.8;
uniform float fast = 0.5;
uniform float hop = 0.0;              // a blast throws them up: how far, of its height
uniform float wave = 0.0;
varying vec3 op;
varying flat float part;
varying flat vec4 inst;
varying vec3 on;
void vertex() {
	inst = INSTANCE_CUSTOM;
	op = VERTEX;
	on = NORMAL;
	part = floor(UV2.x * 10.0 + 0.5);
	float x = mod(inst.g * len + clock * speed + heat_t * fast, len) - len * 0.5;
	float bob = inst.a * (0.10 * sin(clock * 1.9 + x * 0.6 + inst.b * 9.0) + 0.55 * wave * sin(x * 0.5 + clock * 7.0));
	float a = inst.a * (0.06 * sin(clock * 1.5 + x * 0.6 + 1.0) + 0.22 * wave * cos(x * 0.5 + clock * 7.0));
	float up = hop * (0.6 + 0.9 * fract(inst.b * 7.0)) * (part > 0.5 && part != 4.0 ? 1.0 + 0.45 * part : 0.55);        // the dish, the rice, the fish: each higher
	float sp = hop * (inst.b - 0.5) * 2.4 * (part > 0.5 && part != 4.0 ? 1.0 : 0.2);
	vec3 v = VERTEX;
	v.y += 0.05 * gust.x * sin(clock * 40.0 + inst.b * 20.0) * (1.0 - inst.a);
	v.xy = mat2(vec2(cos(a + sp), sin(a + sp)), vec2(-sin(a + sp), cos(a + sp))) * v.xy;
	NORMAL.xy = mat2(vec2(cos(a + sp), sin(a + sp)), vec2(-sin(a + sp), cos(a + sp))) * NORMAL.xy;
	float s = length(MODEL_MATRIX[0].xyz);
	VERTEX = v + vec3(x, bob + up * 2.4, 0.0) / s;
}
void fragment() {
	int k = int(inst.r * 6.99);
	vec3 col = k == 0 ? vec3(0.95, 0.24, 0.13) : k == 1 ? vec3(0.62, 0.03, 0.06) : k == 2 ? vec3(0.95, 0.60, 0.07) : k == 3 ? vec3(0.95, 0.55, 0.45) : k == 4 ? vec3(0.80, 0.74, 0.80) : k == 5 ? vec3(0.22, 0.42, 0.62) : vec3(0.95, 0.20, 0.02);
	vec3 c;
	float gl = 0.3;
	if (part < 0.5) {                                                // a plate, its rim another glaze
		float r = length(op.xz);
		float h = fract(inst.b * 13.0);
		vec3 g = h < 0.3 ? vec3(0.03, 0.10, 0.28) : h < 0.6 ? vec3(0.45, 0.04, 0.03) : h < 0.8 ? vec3(0.03, 0.16, 0.10) : vec3(0.40, 0.24, 0.03);
		c = mix(vec3(0.62, 0.58, 0.50), g, max(step(0.74, r), step(abs(r - 0.52), 0.03)));
		gl = 0.8;
	} else if (part < 1.5) {
		vec2 u = (abs(on.y) > 0.6 ? op.xz : abs(on.x) > 0.6 ? op.zy : op.xy) * 17.0;
		c = vec3(0.86, 0.82, 0.74) * (0.55 + 0.62 * smoothstep(0.2, 0.7, vnoise(u * vec2(1.0, 1.6))));
	} else if (part < 2.5) {
		c = col;
		float v = op.x * 3.2 + op.z * op.z * 2.0;
		if (k == 0 || k == 3) c = mix(c, vec3(1.0, 0.82, 0.76), smoothstep(0.20, 0.10, abs(fract(v) - 0.5)));
		else if (k == 1) c *= 0.8 + 0.4 * vnoise(vec2(op.x * 3.0, op.z * 22.0));
		else if (k == 5) c = mix(vec3(0.6, 0.7, 0.8), c * 0.4, smoothstep(0.0, 0.2, op.z + 0.1 * sin(op.x * 22.0)));
		else if (k == 6) { vec2 g = vec2(op.x, op.z) * 8.0; c = mix(c * 0.4, c * 1.4, smoothstep(0.45, 0.1, length(fract(g) - 0.5))); }
		gl = 1.0;
	} else if (part < 3.5) c = vec3(0.012, 0.030, 0.020);
	else if (part < 4.5) {
		float g = vnoise(vec2(op.x * 3.0, op.y * 34.0 + op.z * 12.0));
		c = mix(vec3(0.24, 0.10, 0.035), vec3(0.50, 0.25, 0.10), g);
		c *= 1.0 - 0.6 * smoothstep(0.05, 0.02, abs(fract(op.y * 4.5) - 0.5));
	} else c = mix(vec3(0.02, 0.16, 0.03), vec3(0.10, 0.38, 0.08), vnoise(op.xz * vec2(4.0, 20.0)));
	ALBEDO = shown(c * 0.9);
	ROUGHNESS = mix(0.9, 0.22, gl);
	SPECULAR = 0.5 * gl + 0.1;
	EMISSION = shown(c * 0.24);
}
