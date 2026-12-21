shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	float w = in_play(uv, 0.02);
	vec2 R = vec2(1280.0, 800.0);
	// the board at work: packets along its tracks, a phosphor in the glass
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	vec2 g = px / 26.0;
	float T = clock * 3.0 + heat_t * 2.5;
	float on = 0.0;
	for (int k = 0; k < 2; k++) {
		vec2 q = k == 0 ? g : g.yx;
		float ln = floor(q.y), f = abs(fract(q.y) - 0.5);
		float use_ = step(0.72, ph(vec2(ln, float(k) + 3.0)));
		float spd = (ph(vec2(ln, float(k))) - 0.5) * 4.0;
		float x = q.x - T * spd;
		float pk = fract(x / 14.0 + ph(vec2(ln, 9.0)));
		float head = smoothstep(0.80, 1.0, spd > 0.0 ? pk : 1.0 - pk);
		float seg = step(0.30, ph(vec2(floor(q.x / 7.0), ln + float(k) * 50.0)));
		on += smoothstep(0.10, 0.03, f) * use_ * seg * (0.10 + 1.5 * head);
		on += smoothstep(0.30, 0.18, length(vec2((fract(q.x / 7.0) - 0.5) * 7.0, fract(q.y) - 0.5))) * use_ * 0.35 * step(0.5, ph(vec2(floor(q.x / 7.0), ln)));
	}
	c += vec3(0.10, 0.85, 0.40) * on * 0.30 * (1.0 - w) * (0.8 + 0.25 * heat + 0.3 * beat * heat * 0.4);
	vec3 s = vec3(0.0);
	for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854; s += max(textureLod(TEXTURE, uv + vec2(cos(a), sin(a)) * (i % 2 == 0 ? 6.0 : 13.0) / R, 0.0).rgb - 0.42, 0.0); }
	c += s * vec3(0.05, 0.10, 0.065) * mix(1.0, 0.3, w);
	float l = lum(c);
	c = mix(c, c * mix(vec3(0.75, 1.10, 0.85), vec3(0.95, 1.06, 0.98), l), 0.55 * (1.0 - w));
	c *= 0.95 + 0.05 * step(0.5, fract(px.y * 0.25));
	float sw = pow(max(0.0, 1.0 - abs(fract(uv.x * 0.5 - clock * 0.12) - 0.5) * 14.0), 2.0);
	c += vec3(0.05, 0.25, 0.12) * sw * (1.0 - 0.8 * w);
	COLOR = vec4(world(c, UV), 1.0);
}
