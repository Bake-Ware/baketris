// THE SUBMARINE: what everything in it shares. The sonar's beam, that goes round the middle of the well and the screen alike; the light in here.
uniform float drive_ = 0.0;
uniform float boom_ = 9.0;        // s since a blast
uniform float danger_ = 0.0;
global uniform vec4 gust;         // x a thing has landed (1, going), yz where

float sb_beam() { return clock * 1.35 + heat_t * 0.25; }
// how long ago the beam went over a place, in turns (0..1); d from the middle it turns about
float sb_ago(vec2 d) { return fract((atan(d.x, d.y) - sb_beam()) / -6.28318); }
// the light a phosphor still has of it
float sb_glow(vec2 d) { return exp(-sb_ago(d) * 5.0) * smoothstep(0.0, 0.012, sb_ago(d)); }
vec3 sb_hue(float h) { return clamp(abs(fract(h + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
// the lamps: a blast puts them out, they come back stuttering
float sb_power() {
	if (boom_ > 3.4) return 1.0;
	float on_ = smoothstep(2.0, 3.2, boom_);
	return mix(0.05, 1.0, step(fract(sin(floor(boom_ * 17.0) * 12.9) * 437.5), on_ * 1.2)) * (boom_ < 0.05 ? 20.0 : 1.0);
}
float sb_alarm() { return max(danger_, smoothstep(0.1, 0.3, boom_) * smoothstep(3.6, 2.8, boom_)); }
// what falls on a wall or a pipe: two lamps in cages, the sea through the ports, the red one that turns
vec3 sb_light(vec3 w, vec3 n) {
	vec3 l = vec3(0.022, 0.050, 0.066) * (0.7 + 0.3 * n.y);
	float s = w.x < 0.0 ? -1.0 : 1.0;
	vec3 d = vec3(s * 12.6, 21.5, -2.5) - w;
	float q = dot(d, d);
	l += vec3(1.35, 0.80, 0.36) * sb_power() * (0.10 + 0.90 * max(dot(n, d) / sqrt(q), 0.0)) / (0.30 + q * 0.0190);
	d = vec3(s * 17.0, 10.0, -4.5) - w;                                                                  // the big port, the sonar
	q = dot(d, d);
	vec3 glow = s < 0.0 ? mix(vec3(0.05, 0.42, 0.60), 0.35 + 0.6 * sb_hue(clock * 0.08), drive_) : mix(vec3(0.05, 0.60, 0.34), vec3(0.8, 0.10, 0.04), danger_ * 0.8);
	l += glow * (0.35 + 0.65 * max(dot(n, d) / sqrt(q), 0.0)) / (0.5 + q * 0.030);
	float al = sb_alarm();
	if (al > 0.01) {
		vec2 e = w.xy - vec2(s * 20.0, 21.0);
		float a = atan(e.x, -e.y) + s * (clock * 4.0);
		l += vec3(1.5, 0.05, 0.02) * al * (0.18 + pow(0.5001 + 0.5 * cos(a), 7.0)) * exp(-length(e) * 0.05);
	}
	return l;
}
