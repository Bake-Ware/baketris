shader_type spatial;
render_mode fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "block.gdshaderinc"
// the cover's burning piece: one body, white hot in its middle, its skin going to flakes of fire at the edges
uniform float cool = 0.0;          // 0 white hot .. 1 only just molten
uniform float grain = 1.0;
varying vec3 op;
varying vec3 on;
varying vec3 wn;
varying flat vec4 inst;
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	NORMAL = bn;
	op = VERTEX;
	on = bn;
	bk_light = vec4(0.0);
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec2 uv = face_uv(op + bk_org, on) * grain;
	vec3 q = abs(block_in(op));
	float rim = on.z > 0.5 ? max(q.x, q.y) * 2.0 : max(q.x, max(q.y, q.z)) * 2.0;
	float f = fbm(uv * vec2(2.6, 1.7) + 3.0);
	float g = fbm(uv * vec2(6.0, 4.0) + f * 2.0);
	float crust = smoothstep(0.50, 0.64, g * 0.72 + f * 0.42 + (rim - 0.6) * 0.16 + cool * 0.12);
	float l = clamp(dot(wn, normalize(vec3(-0.35, 0.55, 0.75))) * 0.5 + 0.5, 0.0, 1.0);
	float h = clamp(1.32 - rim * rim * rim * 0.85 - cool * 0.45 + (f - 0.5) * 0.9, 0.0, 1.4);
	vec3 c = mix(vec3(0.75, 0.05, 0.01), vec3(1.0, 0.20, 0.02), smoothstep(0.15, 0.55, h));
	c = mix(c, vec3(1.35, 0.62, 0.07), smoothstep(0.50, 0.85, h));
	c = mix(c, vec3(1.75, 1.35, 0.55), smoothstep(0.84, 1.25, h));
	c = mix(c, vec3(0.42, 0.035, 0.012), crust * (0.45 + 0.4 * cool));
	c += vec3(1.0, 0.35, 0.05) * smoothstep(0.86, 0.99, rim) * (on.z > 0.5 ? 0.55 : 0.2);
	ALBEDO = c * mix(0.40, 1.0, l);
}
