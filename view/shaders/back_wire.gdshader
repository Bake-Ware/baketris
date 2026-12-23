shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// A drawing machine's screen, green and amber on black: its net, a cross-hair that follows the piece, measures with arrows, numbers that run, a plate each model turns on. OVERDRIVE: a
// shaft of squares comes at us. After a blast the picture tears and is drawn again.
global uniform vec4 piece_at;
uniform float blast = 99.0;
uniform float drive = 0.0;
uniform float energy = 0.0;
const vec3 G = vec3(0.06, 0.80, 0.26), A = vec3(1.0, 0.50, 0.05);
float ln(float d, float w, float px) { return smoothstep(w + px, w * 0.5, d); }
float sg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
// a number of strokes, 0.6 wide, 1 high
float digit(vec2 q, int n) {
	int m[10] = { 119, 36, 93, 109, 46, 107, 123, 37, 127, 111 }; int s = m[n % 10]; float d = 9.0;       // bits: top, upper left, upper right, middle, lower left, lower right, bottom
	if ((s & 1) != 0) d = min(d, sg(q, vec2(0.08, 1.0), vec2(0.52, 1.0))); if ((s & 2) != 0) d = min(d, sg(q, vec2(0.04, 0.55), vec2(0.04, 0.96))); if ((s & 4) != 0) d = min(d, sg(q, vec2(0.56, 0.55), vec2(0.56, 0.96))); if ((s & 8) != 0) d = min(d, sg(q, vec2(0.08, 0.5), vec2(0.52, 0.5)));
	if ((s & 16) != 0) d = min(d, sg(q, vec2(0.04, 0.04), vec2(0.04, 0.45))); if ((s & 32) != 0) d = min(d, sg(q, vec2(0.56, 0.04), vec2(0.56, 0.45))); if ((s & 64) != 0) d = min(d, sg(q, vec2(0.08, 0.0), vec2(0.52, 0.0)));
	return d;
}
float number(vec2 q, float v, int len) { float i = floor(q.x / 0.85); if (i < 0.0 || i >= float(len) || q.y < -0.2 || q.y > 1.2) return 9.0; int n = int(mod(floor(abs(v) / pow(10.0, float(len) - 1.0 - i) + 0.001), 10.0)); return digit(vec2(q.x - i * 0.85, q.y), n); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);
	if (blast < 1.4) { float row = floor(p.y * 1.7); p.x += (ihash(vec2(row, floor(blast * 14.0))) - 0.5) * 7.0 * exp(-blast * 4.0) * step(0.35, ihash(vec2(row, floor(blast * 9.0) + 4.0))); }
	float px = fwidth(p.x) * 1.1;
	vec3 c = vec3(0.0015, 0.0080, 0.0050);
	vec2 g1 = abs(fract(p - vec2(0.5, 0.0)) - 0.5), g5 = abs(fract((p - vec2(0.0, 0.5)) / 5.0) - 0.5) * 5.0;
	c += G * (0.030 * ln(0.5 - max(g1.x, g1.y), 0.02, px) + 0.11 * ln(2.5 - max(g5.x, g5.y), 0.03, px)); c += G * 0.35 * ln(length(vec2(2.5) - g5), 0.09, px);
	// the shaft
	if (drive > 0.01) { vec2 q = abs(p - vec2(0.0, 10.5)) * vec2(0.66, 1.0); float l = max(q.x, q.y), s = log(max(l, 0.2)) * 3.0 - clock * 0.75 - heat_t * 0.12, f = abs(fract(s) - 0.5), w = fwidth(log(max(l, 0.2)) * 3.0); float di = min(abs(q.x - q.y), min(abs(q.x), abs(q.y)) + 0.0); c += A * drive * smoothstep(1.5, 9.0, l) * (ln(0.5 - f, 0.03, w) * 0.80 + ln(di, 0.05, px * 1.5) * 0.45 + 0.10 * exp(-(0.5 - f) * 9.0)); }
	// plates the models turn on, with marks round them
	for (int k = 0; k < 2; k++) { vec2 e = (p - vec2(k == 0 ? -15.3 : 15.4, k == 0 ? 1.6 : 2.2)) * vec2(1.0, 3.6); float l = length(e), an = atan(e.y, e.x) + (k == 0 ? 1.0 : -1.0) * (clock * 0.35 + heat_t * 0.10), w = px * 2.4; vec3 k3 = k == 0 ? G : A; c += k3 * (ln(abs(l - 3.1), 0.03, w) * 0.75 + ln(abs(l - 2.0), 0.02, w) * 0.35 + step(abs(l - 3.55), 0.28) * smoothstep(0.42, 0.46, abs(fract(an * 24.0 / 6.2832) - 0.5)) * 0.55 + 0.10 * exp(-abs(l - 3.1) * 1.6)); }
	// how high the first is, how long the second: arrows, a tick
	float t0 = -18.35; c += G * 0.65 * (ln(max(abs(p.x - t0), max(2.2 - p.y, p.y - 17.6)), 0.03, px) + ln(max(abs(p.x - t0) - 0.35, min(abs(p.y - 2.2), abs(p.y - 17.6))), 0.03, px)); for (int k = 0; k < 2; k++) { float y = k == 0 ? p.y - 2.2 : 17.6 - p.y; c += G * 0.7 * smoothstep(px, -px, max(abs(p.x - t0) - y * 0.28, y - 0.75)) * step(0.0, y); }
	c += A * 0.60 * (ln(max(abs(p.y - 15.3), abs(p.x - 15.4) - 3.0), 0.03, px) + ln(max(abs(p.y - 15.3) - 0.35, abs(abs(p.x - 15.4) - 3.0)), 0.03, px));
	// where the piece is: lines right across, dashed
	float dx = abs(p.x - piece_at.x), dy = abs(p.y - piece_at.y), on_ = step(0.01, piece_at.z);
	c += A * on_ * (ln(dx, 0.03, px) * step(fract(p.y * 0.8), 0.62) + ln(dy, 0.03, px) * step(fract(p.x * 0.8), 0.62)) * 0.55; c += A * on_ * 0.05 * (exp(-dx * 2.5) + exp(-dy * 2.5)); c += A * on_ * smoothstep(px, -px, max(abs(p.y - piece_at.y) - 0.35, abs(abs(p.x) - 13.2) - 0.05)) * 0.8;
	// numbers
	float sz = 0.62; c += G * ln(number((p - vec2(-17.6, 19.9)) / sz, abs(piece_at.x * 100.0 + 500.0), 4), 0.05, px / sz) * 0.9; c += G * ln(number((p - vec2(-17.6, 18.8)) / sz, piece_at.y * 100.0, 4), 0.05, px / sz) * 0.9; c += A * ln(number((p - vec2(14.6, 15.8)) / sz, floor(mod(clock * 7.0, 10000.0)), 4), 0.05, px / sz) * 0.9;
	c += G * 0.8 * smoothstep(px, -px, max(abs(p.x + 14.0) - 0.9, abs(p.y - 20.2) - 0.09)) * step(p.x, -14.9 + 1.8 * energy); c += G * 0.5 * ln(abs(max(abs(p.x + 14.0) - 0.95, abs(p.y - 20.2) - 0.17)), 0.02, px);
	// a wave the sound draws, down at the right
	{ vec2 q = p - vec2(15.4, 0.0); float y = (0.25 + 0.30 * heat * (0.5 + 0.5 * beat)) * sin(q.x * 3.1 + clock * 2.4) * sin(q.x * 0.9 - clock * 0.7); c += A * ln(max(abs(q.y - y) * 0.8, abs(q.x) - 3.2), 0.035, px) * 0.9; }
	// the refresh that walks over it
	float s = fract((p.x + 21.0) / 42.0 - clock * 0.055); c *= 1.0 + 0.7 * exp(-(1.0 - s) * 14.0); c += G * 0.02 * exp(-(1.0 - s) * 20.0);
	c *= 1.0 + 0.30 * heat * beat * 0.5; if (blast < 1.2) c += G * exp(-blast * 4.0) * 0.10; c = mix(c, c.grr * vec3(1.0, 0.25, 0.12) * 1.2, mood.x * 0.45);
	ALBEDO = shown(c);
}
