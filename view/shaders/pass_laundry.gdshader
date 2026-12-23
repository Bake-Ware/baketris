shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
uniform float drive = 0.0;
uniform float boom_ = 9.0;
// The spin cycle takes the whole place round with it; a blast throws suds at the glass that slide down it.
void fragment() {
	vec2 uv = UV;
	float asp = TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x;
	float w = 1.0 - in_play(uv, 0.015);
	vec3 c = textureLod(TEXTURE, uv, 0.0).rgb;
	if (w > 0.01) {
		if (drive > 0.01) {
			vec2 p = (uv - 0.5) * vec2(asp, 1.0), t = vec2(-p.y, p.x) / vec2(asp, 1.0);
			float j = ph(floor(uv / TEXTURE_PIXEL_SIZE)), k = 0.020 * drive * w * smoothstep(0.25, 0.9, length(p)) * (0.7 + 0.5 * beat);
			vec3 s = c;
			for (int i = 1; i <= 4; i++) {
				vec2 u = uv - t * k * (float(i) - j) * 0.5;
				s += mix(textureLod(TEXTURE, u, 0.0).rgb, c, in_play(u, 0.015));
			}
			c = mix(c, s / 5.0, 0.85);
		}
		if (boom_ < 3.4) {
			// dollops of foam, each its own size, that let go one after the other
			float far = boom_ * 2.6, best = 9.0, bh = 0.0;
			vec2 p = uv * vec2(asp, 1.0) * 12.0, bl = vec2(0.0);
			p.y -= boom_ * boom_ * 0.35;
			vec2 id = floor(p);
			for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
				vec2 n = id + vec2(float(i), float(j));
				float h = ph(n + 40.0), h2 = ph(n.yx + 71.0), here = pn(n * 0.23 + 3.0);
				vec2 at = n + 0.5 + (vec2(h, h2) - 0.5) * 0.6;
				vec2 sc = vec2(at.x, at.y + boom_ * boom_ * 0.35) / 12.0 / vec2(asp, 1.0);
				float r = (0.50 + 0.38 * h) * smoothstep(0.34, 0.50, here) * smoothstep(far, far - 0.12, distance(sc, boom_uv.xy)) * smoothstep(1.3 + 2.0 * h2, 0.9 + 1.6 * h2, boom_);
				vec2 l = (p - at) / max(r, 0.001) * vec2(1.0, 1.0);
				float d = dot(l, l);
				if (d < 1.0 && (d - 1.0) * r < best) { best = (d - 1.0) * r; bl = l; bh = h; }
			}
			if (best < 8.0) {
				vec3 n = vec3(bl.x, -bl.y, sqrt(max(1.0 - dot(bl, bl), 0.0)));
				float li = clamp(dot(n, vec3(-0.40, 0.75, 0.53)), 0.0, 1.0);
				vec3 sud = mix(vec3(0.56, 0.72, 0.86), vec3(1.0), smoothstep(0.0, 0.85, li));
				sud += cos(6.2832 * (bh + n.z * 1.3 + vec3(0.0, 0.33, 0.67))) * 0.10 * (1.0 - n.z);
				sud += smoothstep(0.970, 0.99, dot(n, normalize(vec3(-0.45, 0.6, 0.7)))) * 0.4;
				c = mix(c, sud, 0.96 * w * smoothstep(1.0, 0.94, dot(bl, bl)));
			}
		}
	}
	COLOR = vec4(world(c, UV), 1.0);
}
