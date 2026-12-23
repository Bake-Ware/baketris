shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
// Hard light and thick glass. Four lines and the lock is open: everything is drawn towards it, the air freezes as it goes, the alarm turns.
uniform float vent = 0.0;               // 1..0 since a blast
uniform float drive = 0.0;
uniform float side_ = 1.0;
void fragment() {
	vec2 uv = UV;
	float w = in_play(uv, 0.02);
	vec3 c = textureLod(TEXTURE, uv, 0.0).rgb;
	vec2 o = vec2(0.5 + 0.62 * side_, 0.42);
	if (w < 1.0) {
		float t = 1.0 - vent;
		float pull = vent > 0.0 ? smoothstep(0.0, 0.10, t) * smoothstep(1.0, 0.35, t) : 0.0;
		vec2 dir = uv - o;
		float r = length(dir * vec2(1.6, 1.0));
		vec3 s = vec3(0.0), hi = vec3(0.0);
		for (int i = 0; i < 9; i++) {
			float k = (float(i) + ph(FRAGCOORD.xy)) / 9.0;
			vec2 at = uv + dir * k * 0.16 * pull;
			vec3 x = textureLod(TEXTURE, mix(at, uv, step(0.01, in_play(at, 0.02))), 0.0).rgb;
			s += x;
			float a = float(i) * 0.6981;
			hi += max(textureLod(TEXTURE, uv + vec2(cos(a) * 0.625, sin(a)) * (0.005 + 0.007 * k), 0.0).rgb - 0.66, 0.0);
		}
		vec3 q = mix(c, s / 9.0, clamp(pull * 3.0, 0.0, 1.0));
		q += hi / 9.0 * vec3(0.65, 0.85, 1.0) * 0.8;
		if (vent > 0.0) {
			float a = atan(dir.y * 0.625, dir.x) * 26.0;
			float n = pn(vec2(a, r * 5.0 + t * 26.0)) * 0.6 + pn(vec2(a * 2.7, r * 13.0 + t * 44.0)) * 0.4;       // the air goes, and is snow
			float st = smoothstep(0.58, 0.88, n) * pull * smoothstep(0.02, 0.35, r);
			q = mix(q, vec3(0.78, 0.92, 1.0), st * 0.85);
			q += vec3(0.75, 0.90, 1.0) * exp(-r * 5.5) * pull * 0.9;
			float turn_ = pow(0.5 + 0.5 * cos(atan(uv.y - 0.5, (uv.x - 0.5) * 1.6) - t * 15.0), 5.0);
			q = 1.0 - (1.0 - q) * (1.0 - vec3(1.0, 0.07, 0.03) * turn_ * 0.55 * smoothstep(1.0, 0.7, t) * smoothstep(0.0, 0.05, t));
			vec2 e = abs(uv - 0.5) * 2.0;                                     // frost creeps in from the corners
			float fz = max(e.x, e.y) + 0.30 * pn(uv * vec2(64.0, 40.0)) + 0.18 * pn(uv * vec2(170.0, 106.0));
			q = mix(q, vec3(0.72, 0.87, 0.97), smoothstep(1.02, 1.30, fz) * smoothstep(0.05, 0.25, t) * smoothstep(1.0, 0.55, t) * 0.8);
		}
		if (drive > 0.0) {                                                 // the sun in the glass
			vec2 sp = vec2(0.075, 0.44), ax = vec2(0.5, 0.5) - sp;
			for (int i = 0; i < 4; i++) {
				float fi = float(i);
				vec2 g = (uv - (sp + ax * (0.55 + 0.47 * fi * (1.0 + 0.2 * fi)))) * vec2(1.6, 1.0);
				float R = 0.030 + 0.028 * fract(fi * 0.37 + 0.2);
				float hx = max(abs(g.x) * 0.866 + abs(g.y) * 0.5, abs(g.y));
				vec3 gc = i == 0 ? vec3(1.0, 0.5, 0.2) : i == 1 ? vec3(0.2, 0.9, 0.6) : i == 2 ? vec3(0.4, 0.5, 1.0) : vec3(1.0, 0.7, 0.3);
				q += gc * (smoothstep(R, R - 0.006, hx) * 0.10 + smoothstep(0.004, 0.0, abs(hx - R)) * 0.08) * drive;
			}
			vec2 v = (uv - sp) * vec2(1.6, 1.0);
			q += vec3(0.45, 0.65, 1.0) * exp(-abs(v.y) * 90.0) * exp(-abs(v.x) * 1.7) * 0.55 * drive * (0.8 + 0.3 * beat);
		}
		c = mix(q, c, w);
	}
	COLOR = vec4(world(c, UV), 1.0);
}
