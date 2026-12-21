shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// a blast's front: air pushed out, lit from behind, ragged, thinning as it goes; k 0..1 its life
global uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec3 col : source_color = vec3(1.0);
uniform float power = 1.0;
uniform float k = 0.0;
uniform float sd = 0.0;
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q);
	vec2 d = q / (r + 0.0001);
	float n = textureLod(noise_tex, d * 0.020 + sd, 0.0).r * 0.6 + textureLod(noise_tex, d * 0.055 + vec2(sd, r * 0.02), 0.0).g * 0.4;
	float e = r - 0.80 - (n - 0.5) * 0.14;
	float w = mix(0.05, 0.16, k);
	float front = exp(-e * e / (w * w * 0.16)) * step(e, 0.0) + exp(-e * e / 0.0008) * step(0.0, e);
	float wake = smoothstep(-0.75, 0.0, e) * step(e, 0.0) * (0.10 + 0.26 * n * n);
	float rays = pow(textureLod(noise_tex, d * 0.11 + sd * 3.0, 0.0).r, 3.0) * smoothstep(-0.7, -0.1, e) * step(e, 0.0) * 0.5 * (1.0 - k);
	ALBEDO = col * power * (front * (0.35 + 0.65 * n) + wake + rays) * pow(1.0 - k, 1.7) * smoothstep(1.0, 0.94, r);
}
