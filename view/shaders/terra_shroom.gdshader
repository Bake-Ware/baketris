shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
uniform float drive = 0.0;
varying flat vec4 inst;           // x its colour, y a seed
varying float cap_;
varying vec3 op;
varying vec3 wn;
varying vec3 wp;
void vertex() {
	inst = INSTANCE_CUSTOM;
	cap_ = UV2.x;
	op = VERTEX;
	float sw = sin(clock * 0.8 + inst.y * 30.0) * 0.04;
	VERTEX.x += sw * VERTEX.y;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 hue = inst.x < 0.34 ? vec3(0.03, 0.55, 0.75) : inst.x < 0.67 ? vec3(0.92, 0.24, 0.05) : vec3(0.50, 0.12, 0.85);
	float lam = clamp(dot(n, normalize(vec3(-0.50, 0.78, 0.38))), 0.0, 1.0);
	float pulse = 0.55 + 0.45 * sin(clock * 1.3 + inst.y * 40.0) * 0.5 + 0.35 * beat * heat * 0.4;
	vec3 c;
	if (cap_ > 0.5) {
		float under = smoothstep(0.02, -0.12, n.y);
		float gill = 0.6 + 0.4 * abs(sin(atan(op.z, op.x) * 22.0));
		vec2 q = vec2(atan(op.x, op.z) * 2.2, op.y * 7.0), qi = floor(q);
		float h = ihash(qi + floor(inst.y * 90.0));
		float dot_ = smoothstep(0.08, -0.02, length(q - qi - 0.5) - 0.10 - 0.20 * h) * step(0.3, h);
		c = mix(hue * 0.60, vec3(1.0, 0.95, 0.86), dot_ * 0.8) * (0.30 + 0.95 * lam);
		c = mix(c, mix(hue, vec3(1.0, 0.95, 0.8), 0.35) * gill * (0.55 + 0.6 * pulse), under);
		c += hue * pow(1.0 - clamp(n.z, 0.0, 1.0), 2.0) * 0.40;
	} else c = mix(vec3(0.80, 0.74, 0.62), hue, 0.18) * (0.22 + 0.65 * lam) * (0.55 + 0.45 * smoothstep(0.0, 0.8, op.y)) + hue * 0.35 * smoothstep(0.45, 1.0, op.y) * pulse;
	vec3 night = hue * (cap_ > 0.5 ? 0.75 + 0.9 * beat : 0.30) + c * 0.12;
	c = mix(c, night, drive);
	c *= 1.0 + 0.10 * heat;
	c *= mix(1.0, 0.45, smoothstep(-6.0, -20.0, wp.z));
	ALBEDO = shown(c);
}
