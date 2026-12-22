shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float T = clock * 0.5 + heat_t * 0.4;
	// a wall of posts: white cards on grey, pictures in them
	c = vec3(0.60, 0.62, 0.68);
	vec2 g = vec2(abs(q.x) - 1.08, q.y + (q.x > 0.0 ? 1.0 : -1.0) * 0.0);
	float s = q.x > 0.0 ? 1.0 : -1.0;
	float y = q.y - T * 0.16 * (q.x > 0.0 ? 1.0 : 0.8) + (q.x > 0.0 ? 0.3 : 0.0);
	float H = 0.98;
	float id = floor(y / H);
	float fy = (fract(y / H) - 0.5) * H;
	vec2 d = vec2(g.x, fy);
	float card = max(abs(d.x) - 0.44, abs(d.y) - 0.455);
	c = mix(c, vec3(0.40, 0.42, 0.48), smoothstep(0.03, 0.0, card) * 0.5);
	if (card < 0.0) {
		c = vec3(0.93);
		float lay = floor(ihash(vec2(id, s)) * 3.0);
		vec2 in_ = vec2(d.x, d.y + 0.02);
		vec2 cell_ = vec2(0.0);
		vec2 u;
		float n;
		if (lay < 1.0) { u = in_ / vec2(0.41, 0.40); n = 0.0; }                              // one picture
		else if (lay < 2.0) { n = floor(in_.y / 0.40 + 1.0); u = vec2(in_.x / 0.41, (in_.y - (n - 0.5) * 0.40) / 0.195); }          // one over another: two ways to feel
		else { vec2 nn = floor(in_ / vec2(0.41, 0.40) + 1.0); n = nn.x + nn.y * 2.0; u = (in_ - (nn - 0.5) * vec2(0.41, 0.40)) / vec2(0.20, 0.195); }      // four
		float pic = max(abs(u.x), abs(u.y));
		if (pic < 1.0) {
			float sd = id * 7.0 + n * 3.0 + s * 11.0;
			vec3 a = 0.5 + 0.35 * cos(6.2832 * (ihash(vec2(sd, 1.0)) + vec3(0.0, 0.33, 0.67)));
			vec3 b = 0.5 + 0.35 * cos(6.2832 * (ihash(vec2(sd, 2.0)) + vec3(0.1, 0.4, 0.7)));
			float st = ihash(vec2(sd, 3.0));
			c = st < 0.33 ? mix(a, b, step(0.5, fract(atan(u.y + 0.2, u.x) * 1.91 + T * 0.4))) : st < 0.66 ? mix(a, b, u.y * 0.5 + 0.5) : mix(a, b, step(0.0, u.y + 0.3 + 0.1 * sin(u.x * 5.0)));
			float bob = 0.05 * sin((clock * 2.0 + heat_t * 2.0) + sd);
			vec2 w = u - vec2(0.25 * (ihash(vec2(sd, 4.0)) - 0.5), -0.28 + bob);
			float bd = length(w * vec2(0.9 + 0.3 * ihash(vec2(sd, 5.0)), 1.0)) - 0.52 - 0.06 * sin(atan(w.y, w.x) * 4.0 + sd);
			vec3 sk = mix(vec3(1.0, 0.90, 0.70), 0.5 + 0.4 * cos(6.2832 * (ihash(vec2(sd, 6.0)) + vec3(0.0, 0.33, 0.67))), 0.5);
			if (bd < 0.0) c = sk;
			if (abs(bd) < 0.04) c = vec3(0.04);
			vec2 e = vec2(abs(w.x) - 0.18, w.y - 0.14);
			float ey = 0.07 + 0.05 * ihash(vec2(sd, 7.0));
			if (bd < -0.05 && length(e) < ey) c = vec3(0.03);
			if (bd < -0.05 && length(e - vec2(0.02, 0.03)) < ey * 0.4) c = vec3(1.0);
			float mo = ihash(vec2(sd, 8.0));
			float my = mo < 0.33 ? abs(w.y + 0.18 - w.x * w.x * 1.2) : mo < 0.66 ? abs(w.y + 0.14 + w.x * w.x * 1.2) : abs(length(w - vec2(0.0, -0.18)) - 0.09);
			if (bd < -0.05 && my < 0.035 && abs(w.x) < 0.24) c = vec3(0.03);
			if (ihash(vec2(sd, 9.0)) > 0.7) { vec2 fl = u - vec2(0.55, 0.5); float an = atan(fl.y, fl.x); if (length(fl) < 0.18 + 0.07 * sin(an * 8.0 + T * 6.0)) c = vec3(1.0, 0.75, 0.1); }
		}
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
