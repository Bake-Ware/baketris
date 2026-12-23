shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// a traffic light's glass, seen on the slant: which 0 red 1 amber 2 green; on_: how it shines
uniform vec3 on_ = vec3(0.0);
varying flat int k;
void vertex() { k = int(UV2.x * 20.0 + 0.5); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float r = length(p);
	if (r > 1.0) discard;
	vec3 col = k == 0 ? vec3(1.0, 0.045, 0.03) : k == 1 ? vec3(1.0, 0.46, 0.02) : vec3(0.03, 0.95, 0.30);
	float o = k == 0 ? on_.x : k == 1 ? on_.y : on_.z;
	vec2 g = abs(fract(p * 4.0) - 0.5);
	float tex = 0.75 + 0.35 * smoothstep(0.5, 0.2, max(g.x, g.y));
	vec3 c = col * mix(0.07, 1.05, o) * tex * (1.0 - 0.35 * r * r) + vec3(1.0) * o * 0.35 * exp(-r * r * 5.0);
	c += vec3(0.5) * smoothstep(0.24, 0.10, length(p - vec2(-0.35, 0.45))) * 0.25;
	if (r > 0.93) c = vec3(0.01);
	ALBEDO = shown(c);
}
