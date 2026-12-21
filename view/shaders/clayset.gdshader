shader_type spatial;
#include "common.gdshaderinc"
uniform vec3 col : source_color = vec3(0.5, 0.8, 0.4);
uniform vec3 col2 : source_color = vec3(0.4, 0.7, 0.35);
uniform float lumpy = 0.16;
uniform float scale = 0.7;
varying vec3 op;
varying vec3 wn;
void vertex() {
	float st = floor(clock * 6.0);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float n = inoise(w.xy * scale + st * 0.9) + inoise(w.yz * scale + 5.0 + st * 0.6) - 1.0;
	VERTEX += NORMAL * n * lumpy;
	op = w;
	wn = NORMAL;
}
void fragment() {
	vec3 a = abs(wn);
	vec2 u = a.z > a.x && a.z > a.y ? op.xy : a.x > a.y ? op.zy : op.xz;
	float l = ifbm(u * 0.9);
	vec2 c = floor(u * 0.55) + 0.5;
	vec2 t = u * 0.55 - c + (vec2(ihash(c), ihash(c + 7.0)) - 0.5) * 0.5;
	float r = length(t);
	float wh = sin(r * 60.0 + l * 5.0) * smoothstep(0.34, 0.1, r);
	float h = l * 0.35 + wh * 0.012 - smoothstep(0.3, 0.0, r) * 0.06;
	vec2 g = vec2(dFdx(h), -dFdy(h)) * 20.0;
	NORMAL = normalize(NORMAL + vec3(-g, 0.0));
	ALBEDO = mix(col2, col, smoothstep(0.3, 0.7, l)) * (0.95 + 0.06 * wh);
	ROUGHNESS = 0.65;
	SPECULAR = 0.25;
}
