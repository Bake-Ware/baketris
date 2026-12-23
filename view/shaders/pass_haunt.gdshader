shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
uniform float drive = 0.0;
uniform float danger_ = 0.0;
uniform float boom_ = 9.0;
// When it gets tight hands come in from both sides, long ones, that are only shadows. A blast leaves it all in the moon's light.
float cap(vec2 p, vec2 a, vec2 b, float ra, float rb) { vec2 d = b - a; float h = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0); return length(p - a - d * h) - mix(ra, rb, h); }
float hand(vec2 p, float s) {         // from the left edge, its fingers towards +x
	float cl = 0.10 * sin(clock * 1.7 + s * 2.0) + 0.06 * sin(clock * 3.1 + s);
	float d = cap(p, vec2(-0.55, -0.10), vec2(-0.05, 0.0), 0.070, 0.095);
	for (int i = 0; i < 4; i++) {
		float fi = float(i) - 1.5, a = fi * 0.34 + cl * (0.6 + 0.3 * fi);
		vec2 k0 = vec2(0.01, fi * 0.052), k1 = k0 + vec2(cos(a), sin(a)) * (0.17 - 0.018 * fi * fi);
		float b = a - 0.55 - cl * 2.0 + fi * 0.05;
		vec2 k2 = k1 + vec2(cos(b), sin(b)) * 0.13, k3 = k2 + vec2(cos(b - 0.5), sin(b - 0.5)) * 0.10;
		d = min(d, min(cap(p, k0, k1, 0.030, 0.021), min(cap(p, k1, k2, 0.021, 0.014), cap(p, k2, k3, 0.014, 0.002))));
	}
	vec2 t1 = vec2(0.04, -0.17 + cl * 0.2);
	d = min(d, min(cap(p, vec2(-0.08, -0.05), t1, 0.040, 0.024), cap(p, t1, t1 + vec2(0.13, -0.02), 0.022, 0.003)));
	return d;
}
void fragment() {
	vec2 uv = UV;
	float asp = TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x;
	float w = 1.0 - in_play(uv, 0.015);
	vec3 c = textureLod(TEXTURE, uv, 0.0).rgb;
	if (w > 0.01) {
		vec2 p = vec2(uv.x * asp, 1.0 - uv.y);
		if (danger_ > 0.12) {
			float z = min(asp, 1.25) * 0.80, far = smoothstep(0.10, 1.0, danger_);
			float d = 9.0;
			for (int i = 0; i < 2; i++) {
				float s = float(i);
				vec2 q = vec2(i == 0 ? p.x : asp - p.x, p.y - (i == 0 ? 0.62 : 0.40) - 0.03 * sin(clock * 0.9 + s * 3.0)) / z;
				q.x -= mix(-0.45, 0.10, far) + 0.03 * sin(clock * 1.3 + s);
				if (q.x < 0.6) d = min(d, hand(q, s));
			}
			c = mix(c, c * 0.10 + vec3(0.0, 0.012, 0.008), smoothstep(0.012, -0.012, d) * w * 0.94);
			c += vec3(0.05, 0.50, 0.25) * exp(-max(d, 0.0) * 30.0) * smoothstep(-0.004, 0.004, d) * w * 0.22 * far;
		}
		if (drive > 0.01) {
			float n = pn(p * 3.0 + vec2(clock * 0.25, -clock * 0.5)) * 0.6 + pn(p * 7.0 + vec2(-clock * 0.4, -clock * 0.9)) * 0.4;
			c += mix(vec3(0.05, 0.60, 0.40), vec3(0.30, 0.25, 0.90), pn(p * 1.3 + clock * 0.1)) * smoothstep(0.45, 0.85, n) * drive * w * (0.24 + 0.14 * beat);
		}
		if (boom_ < 3.4) {
			float k = smoothstep(0.05, 0.3, boom_) * smoothstep(3.4, 1.6, boom_) * w;
			c = mix(c, vec3(lum(c)) * vec3(0.62, 0.92, 1.12), k * 0.75);
		}
	}
	COLOR = vec4(world(c, UV), 1.0);
}
