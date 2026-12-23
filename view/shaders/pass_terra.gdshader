shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
uniform float run = 0.0;          // how far the drops have run (it goes faster when it rains hard, and a blast shakes them all loose)
uniform float drive = 0.0;
uniform float shook = 0.0;
// The glass of it is in front of everything: breath on it, beads that hang there, and drops that run, wipe a way clear and bend
// what is behind them.
// one drop in each strip of glass: xy which way it bends the light, z the drop, w the way it has wiped
vec4 runner(vec2 p, float n, float t, float sd) {
	float cx = floor(p.x * n), h = ph(vec2(cx, sd)), h2 = ph(vec2(cx, sd + 7.0));
	if (h > 0.62) return vec4(0.0);
	float w = 1.0 / n;
	float T = t * (0.55 + 0.9 * h2) + h * 9.0;
	T += 0.055 * sin(T * 21.0) + 0.02 * sin(T * 47.0);                  // it stops, gathers, goes on
	float lap = floor(T), y = (T - lap) * 1.7 - 0.25;
	float h3 = ph(vec2(cx, sd + 13.0 + lap));
	float x0 = (cx + 0.5 + (h3 - 0.5) * 0.5) * w;
	float wig = (pn(vec2(p.y * 9.0, cx + sd + lap * 3.0)) - 0.5) * w * 0.55, wigh = (pn(vec2(y * 9.0, cx + sd + lap * 3.0)) - 0.5) * w * 0.55;
	float R = w * (0.16 + 0.13 * h3);
	vec2 d = p - vec2(x0 + wigh, y);
	d.y *= d.y < 0.0 ? 0.62 : 1.0;
	float r = length(d) / R;
	float drop = smoothstep(1.0, 0.82, r);
	float up = y - p.y;                                                   // above it: where it has been
	float tr = abs(p.x - x0 - wig);
	float wipe = smoothstep(R * 0.95, R * 0.55, tr) * step(0.0, up) * smoothstep(0.62, 0.05, up);
	float by = p.y * 34.0 + cx * 3.0, bi = floor(by), bh = ph(vec2(bi, cx + sd));
	vec2 bd = vec2(p.x - x0 - wig, (by - bi - 0.5) / 34.0);
	float bR = R * (0.20 + 0.45 * bh) * smoothstep(0.55, 0.1, up);
	float br = length(bd) / max(bR, 1e-5);
	float bead = smoothstep(1.0, 0.7, br) * step(0.02, up) * step(0.35, bh);
	vec2 bend = drop > 0.0 ? d / R * drop : bd / max(bR, 1e-5) * bead;
	return vec4(bend, max(drop, bead), wipe);
}
void fragment() {
	vec2 uv = UV;
	float asp = TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x;
	float w = in_play(uv, 0.012);
	vec3 c;
	if (w >= 0.999) c = textureLod(TEXTURE, uv, 0.0).rgb;
	else {
		vec2 p = uv * vec2(asp, 1.0);
		vec4 a = runner(p, 15.0, run, 3.0), b = runner(p + vec2(0.031, 0.0), 27.0, run * 0.8, 11.0);
		vec4 d = a.z > 0.01 ? a : b;
		float wipe = max(a.w, b.w * 0.8);
		// beads that hang there
		vec2 g = p * 21.0, gi = floor(g); float gh = ph(gi + 5.0), gl = fract(gh * 7.0 + run * 0.35);
		vec2 gd = g - gi - 0.5 - 0.55 * (vec2(fract(gh * 13.0), fract(gh * 37.0)) - 0.5);
		float gR = (0.08 + 0.20 * fract(gh * 91.0)) * smoothstep(0.0, 0.2, gl) * smoothstep(1.0, 0.85, gl) * step(0.45, gh);
		float gr = length(gd) / max(gR, 1e-4), bd = smoothstep(1.0, 0.72, gr);
		if (d.z < 0.01 && bd > 0.0) { d.xy = gd / max(gR, 1e-4) * bd; d.z = bd; }
		d *= 1.0 - w;
		// breath on the glass: at its edges, and more of it as the stack climbs
		vec2 e = min(uv, 1.0 - uv) * vec2(asp, 1.0);
		float ed = min(e.x, e.y * 1.3);
		float fn = pn(p * 5.0) * 0.6 + pn(p * 13.0) * 0.4;
		float fog = smoothstep((0.17 + 0.34 * mood.x) * min(asp, 1.0), -0.03, ed - (fn - 0.5) * 0.20 * min(asp, 1.0)) * (0.55 + 0.35 * mood.x) * (1.0 - w) * (1.0 - wipe * 0.95) * (1.0 - 0.6 * drive);
		vec2 o = vec2(1.0 / asp, 1.0) * 0.0060;
		vec2 off = -d.xy * d.z * vec2(1.0 / asp, 1.0) * 0.052;
		c = textureLod(TEXTURE, uv + off, 0.0).rgb;
		if (fog > 0.01) {
			vec3 bl = 0.25 * (textureLod(TEXTURE, uv + o, 0.0).rgb + textureLod(TEXTURE, uv - o, 0.0).rgb + textureLod(TEXTURE, uv + o * vec2(1.0, -1.0), 0.0).rgb + textureLod(TEXTURE, uv + o * vec2(-1.0, 1.0), 0.0).rgb);
			c = mix(c, mix(bl, vec3(0.62, 0.74, 0.68), 0.30) + (ph(floor(uv / TEXTURE_PIXEL_SIZE * 0.5)) - 0.5) * 0.02, fog * (1.0 - d.z));
		}
		if (d.z > 0.0) {                                                  // the drop itself: dark at the top, light gathered below, a glint
			float dd = dot(d.xy, vec2(-0.35, 0.9));
			c *= 1.0 + 0.45 * dd * d.z;
			c += vec3(0.85, 1.0, 0.92) * smoothstep(0.35, 0.12, length(d.xy - vec2(-0.32, -0.42))) * d.z * 0.65;
			c += vec3(0.4, 1.0, 0.8) * d.z * drive * 0.12;
		}
		// the pane: a window lies in it, very faint, and it is thick at its rim
		float re = smoothstep(0.02, 0.0, abs(fract((p.x - p.y * 0.35) * 1.15 + 0.1) - 0.5) - 0.17) * smoothstep(0.9, 0.1, uv.y) * smoothstep(0.30, 0.55, abs(uv.x - 0.5) * 1.3);
		c += vec3(0.75, 0.95, 0.90) * re * 0.035 * (1.0 - w);
		c = mix(c, c * vec3(0.55, 0.85, 0.75) + vec3(0.02, 0.07, 0.05), smoothstep(0.022, 0.0, ed) * (1.0 - w) * 0.8);
		c += vec3(0.8, 1.0, 0.9) * smoothstep(0.004, 0.0, abs(ed - 0.020)) * 0.18 * (1.0 - w);
	}
	COLOR = vec4(world(c, UV), 1.0);
}
