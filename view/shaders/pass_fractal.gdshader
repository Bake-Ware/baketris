shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// the picture inside the picture inside the picture
	float w = in_play(uv, 0.015);
	c = textureLod(TEXTURE, uv, 0.0).rgb;
	float hot = smoothstep(0.3, 3.0, heat);
	vec2 d = uv - 0.5;
	float an = atan(d.y, d.x);
	vec3 e = vec3(0.0);
	float k = 1.0;
	for (int i = 1; i <= 4; i++) {
		float s = pow(0.72 - 0.03 * beat * hot, float(i));
		float a = float(i) * 0.10 * sin(clock * 0.4) * (1.0 + hot);
		vec2 u = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * (d * vec2(1.6, 1.0)) / vec2(1.6, 1.0) / s;
		float in_ = step(abs(u.x), 0.5) * step(abs(u.y), 0.5);
		float hole = step(0.17, abs(u.x));                       // never the well inside the well
		vec3 t = textureLod(TEXTURE, u + 0.5, 0.0).rgb;
		vec2 fr = abs(abs(u) - 0.5);
		float line = smoothstep(0.004 / s, 0.0, min(fr.x * 1.6, fr.y)) * in_;
		e += (max(t - 0.12, 0.0) * hole * 0.16 * (0.45 + 0.55 * hot) + vec3(0.35, 0.55, 1.0) * line * 0.22 * (0.5 + hot)) * k * in_;
		k *= 0.72;
	}
	c += e * (1.0 - w);
	COLOR = vec4(world(c, UV), 1.0);
}
