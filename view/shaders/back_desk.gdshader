shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	vec2 g = floor(q * 200.0);                               // 640 by 400
	c = vec3(0.0, 0.133, 0.133);
	float pt = mod(g.x + g.y, 4.0) < 1.0 && mod(g.x, 2.0) < 1.0 ? 1.0 : 0.0;
	
	float T = floor((clock * 3.0 + heat_t * 3.0)) / 3.0;
	int wins = 7;
	for (int i = 0; i < wins; i++) {
		float fi = float(i);
		vec2 pos[7] = {vec2(-196.0, 60.0), vec2(168.0, 96.0), vec2(-210.0, -78.0), vec2(190.0, -62.0), vec2(-150.0, 128.0), vec2(230.0, 20.0), vec2(-246.0, -10.0)};
		vec2 siz[7] = {vec2(92.0, 60.0), vec2(84.0, 46.0), vec2(80.0, 56.0), vec2(90.0, 66.0), vec2(64.0, 30.0), vec2(58.0, 40.0), vec2(52.0, 34.0)};
		int reps = heat > 1.5 ? 4 : 1;                        // dragged, it leaves itself behind
		for (int r = 0; r < reps; r++) {
			vec2 o = pos[i];
			if (reps > 1) o += floor(vec2(sin(T * 0.6 + fi * 2.0 - float(reps - r) * 0.22), cos(T * 0.8 + fi - float(reps - r) * 0.22)) * 26.0);
			vec2 d = g - o;
			vec2 s = siz[i];
			if (abs(d.x) <= s.x && abs(d.y) <= s.y) {
				c = vec3(0.604);
				float l = min(d.x + s.x, s.y - d.y), rr = min(s.x - d.x, d.y + s.y);
				if (l < 2.0) c = l < 1.0 ? vec3(0.604) : vec3(1.0);
				if (rr < 2.0) c = rr < 1.0 ? vec3(0.0) : vec3(0.133);
				float ty = s.y - d.y;
				if (ty > 3.0 && ty < 15.0 && abs(d.x) < s.x - 3.0) {
					c = mix(vec3(0.20, 0.01, 0.16), vec3(0.75, 0.22, 0.10), (d.x + s.x) / (2.0 * s.x));
					if (mod(ty, 3.0) < 1.0 && d.x > -s.x * 0.35 && d.x < s.x - 18.0) c *= 0.6;
					float tx = d.x + s.x;
					if (tx > 8.0 && tx < s.x * 0.6 && ty > 6.0 && ty < 12.0 && ihash(floor(vec2(tx * 0.34, 1.0 + fi))) > 0.22 && ihash(vec2(floor(tx), floor(ty) + fi * 9.0)) > 0.42) c = vec3(1.0);
					vec2 cb = vec2(s.x - 10.0 - d.x, ty - 9.0);
					if (abs(cb.x) + abs(cb.y) < 5.0) c = abs(cb.x) + abs(cb.y) < 3.5 ? vec3(0.55) : vec3(0.01);
				}
				vec2 in_ = vec2(d.x + s.x - 6.0, d.y + s.y - 6.0);
				vec2 is = vec2(2.0 * s.x - 12.0, 2.0 * s.y - 26.0);
				if (in_.x > 0.0 && in_.y > 0.0 && in_.x < is.x && in_.y < is.y) {
					vec2 n = in_ / is;
					if (i == 0) {                              // a drawing being done
						c = vec3(1.0);
						float y = 0.35 + 0.22 * sin(n.x * 9.0) ;
						float done = fract(T * 0.07);
						if (n.x < done && abs(n.y - y) < 0.05) c = vec3(0.75, 0.05, 0.12);
						if (length((n - vec2(0.75, 0.75)) * vec2(1.5, 1.0)) < 0.16) c = vec3(0.95, 0.65, 0.05);
						if (n.y < 0.16 + 0.05 * sin(n.x * 14.0)) c = vec3(0.10, 0.45, 0.12);
						if (n.x < 0.12) c = mod(floor(n.y * 8.0), 2.0) < 1.0 ? vec3(0.45) : vec3(0.62);
					} else if (i == 1) {                       // copying, for ever
						c = vec3(0.604);
						float pr = fract(T * 0.05);
						if (n.y > 0.22 && n.y < 0.46) c = n.x < pr && mod(in_.x, 8.0) < 6.0 ? vec3(0.06, 0.02, 0.40) : vec3(0.95);
						vec2 fp_ = vec2(mod(in_.x - T * 22.0, 60.0) - 30.0, (n.y - 0.72) * 60.0);
						if (abs(fp_.x) < 6.0 && abs(fp_.y) < 8.0) c = abs(fp_.x) > 5.0 || abs(fp_.y) > 7.0 ? vec3(0.02) : mod(fp_.y + 20.0, 3.0) < 1.0 && abs(fp_.x) < 4.0 ? vec3(0.3) : vec3(1.0);
					} else if (i == 2) {                       // a list of things
						c = vec3(1.0);
						float row = floor(in_.y / 9.0);
						float ry = mod(in_.y, 9.0);
						if (row == floor(mod(T, 9.0))) c = vec3(0.06, 0.02, 0.40);
						if (in_.x > 4.0 && in_.x < 11.0 && ry > 1.0 && ry < 8.0) c = mod(row, 3.0) < 1.0 ? vec3(0.95, 0.75, 0.15) : mod(row, 3.0) < 2.0 ? vec3(0.1, 0.5, 0.7) : vec3(0.7, 0.2, 0.3);
						if (in_.x > 16.0 && in_.x < 30.0 + 50.0 * ihash(vec2(row, 2.0)) && ry > 2.0 && ry < 7.0 && ihash(floor(vec2(in_.x, ry + row * 11.0))) > 0.45) c = row == floor(mod(T, 9.0)) ? vec3(1.0) : vec3(0.02);
					} else if (i == 3) {                       // something round a black box that never stops
						c = vec3(0.0);
						for (int k = 0; k < 4; k++) {
							float kt = clock * 0.7 - float(k) * 0.25;
							vec2 p1 = abs(fract(vec2(kt * 0.31, kt * 0.43)) * 2.0 - 1.0), p2 = abs(fract(vec2(kt * 0.37 + 0.4, kt * 0.29 + 0.2)) * 2.0 - 1.0);
							vec2 pa = n - p1, ba = p2 - p1;
							float dd = length((pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) * is);
							if (dd < 1.3) c = k == 0 ? vec3(0.2, 1.0, 0.5) : k == 1 ? vec3(1.0, 0.8, 0.1) : k == 2 ? vec3(1.0, 0.2, 0.5) : vec3(0.2, 0.5, 1.0);
						}
					} else {                                   // are you sure? two buttons
						c = vec3(0.604);
						vec2 ic = in_ - vec2(14.0, is.y - 12.0);
						if (length(ic) < 8.0) c = abs(ic.x) < 1.5 && (ic.y > -1.0 || ic.y < -3.0) && abs(ic.y) < 6.0 ? vec3(1.0) : vec3(0.75, 0.04, 0.10);
						for (int b = 0; b < 2; b++) {
							vec2 bc = in_ - vec2(is.x * (0.3 + 0.4 * float(b)), 9.0);
							if (abs(bc.x) < 15.0 && abs(bc.y) < 6.0) c = bc.x < -13.5 || bc.y > 4.5 ? vec3(0.95) : bc.x > 13.5 || bc.y < -4.5 ? vec3(0.1) : vec3(0.604);
						}
						if (in_.x > 28.0 && in_.y > is.y * 0.55 && ihash(floor(vec2(in_.x, in_.y * 0.5) + fi * 7.0)) > 0.62 && mod(in_.y, 8.0) < 5.0) c = vec3(0.02);
					}
				}
			}
		}
	}
	// the pointer, busy
	vec2 mp = g - floor(vec2(sin(clock * 0.5) * 190.0, cos(clock * 0.37) * 120.0));
	vec2 mo = vec2(mp.x, -mp.y);
	if (mo.x >= 0.0 && mo.y >= 0.0 && mo.x <= mo.y * 0.72 && mo.y < 17.0 - mo.x * 0.5) c = mo.x < 1.0 || mo.x > mo.y * 0.72 - 1.2 || mo.y > 16.0 - mo.x * 0.5 ? vec3(0.0) : vec3(1.0);
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
