shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
// where the piece will land: one line round the whole of it, in its own colour made clear against the
// wall, and hardly anything inside. One flat square a cell (it lies in the blocks' front plane).
#include "common.gdshaderinc"
uniform vec3 pals[7];
uniform float strength = 1.0;
uniform float light = 0.0;          // 1: against a light wall
uniform vec4 ink = vec4(0.0);       // a colour of its own instead of the piece's
varying flat vec4 inst;             // rgb, how bright
varying flat ivec2 nb;              // the piece's own cells beside it, and which corners between those are filled
varying vec2 op;
bool has_(int bits, int b) { return (bits & b) != 0; }
void vertex() {
	float k = floor(INSTANCE_CUSTOM.x / 4.0 + 0.0001);
	inst = vec4(pals[clamp(int(k), 0, 6)], INSTANCE_CUSTOM.x - k * 4.0);
	nb = ivec2(int(floor(INSTANCE_CUSTOM.y / 16.0) + 0.5), int(floor(INSTANCE_CUSTOM.w) + 0.5));
	op = VERTEX.xy;
	VERTEX.z += 0.44;
}
void fragment() {
	bool wx = has_(nb.x, op.x > 0.0 ? 8 : 4), wy = has_(nb.x, op.y > 0.0 ? 1 : 2);
	bool full = has_(nb.y, (op.y > 0.0 ? 1 : 4) * (op.x > 0.0 ? 2 : 1));
	vec2 a = 0.5 - abs(op);                      // how far inside each edge
	float d = 9.0;
	if (!wx) d = min(d, a.x);
	if (!wy) d = min(d, a.y);
	if (wx && wy && !full) d = min(d, length(a));          // (the inside of the piece's corner)
	float px = fwidth(op.x) + 0.0005;
	float w = 0.085;
	float ln = smoothstep(0.02 - px, 0.02 + px, d) * smoothstep(w + px, w - px, d);
	float in_ = smoothstep(0.42, w, d) * step(w, d);
	vec3 c = mix(inst.rgb, vec3(1.0, 0.32, 0.05), armed * 0.8);
	float m = max(c.r, max(c.g, c.b)) + 0.001;
	vec3 clear_ = mix(c / m, vec3(1.0), 0.14);       // as bright as it goes, a little white in it
	vec3 dark = c / m * 0.24;
	c = mix(clear_, dark, light);
	c = mix(c, ink.rgb, ink.a) * mix(1.0, inst.a, 1.0 - light);
	ALBEDO = c;
	ALPHA = clamp(ln * 0.95 + in_ * in_ * 0.12 + 0.03 * step(0.02, d), 0.0, 1.0) * strength;
	ALBEDO = shown(ALBEDO);
}
