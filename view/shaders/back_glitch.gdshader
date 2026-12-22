shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
uniform sampler2D font : filter_nearest;
void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float T = clock + heat_t * 0.8;
	// source, going up the screen, in four windows; some of it not what was written
	vec2 px = (q / 1.12 * vec2(0.625, 1.0) * 0.5 + 0.5) * vec2(1280.0, 800.0);
	float col_ = floor(px.x / 320.0);
	float spd = 2.0 + 3.0 * ihash(vec2(col_, 1.0));
	vec2 cs = vec2(12.0, 16.0);
	float ln = floor((800.0 - px.y) / cs.y) + floor(T * spd);
	vec2 id = vec2(floor(mod(px.x, 320.0) / cs.x), ln);
	float indent = floor(ihash(vec2(ln, col_ + 4.0)) * 4.0) * 2.0;
	float len = indent + floor(3.0 + ihash(vec2(ln, col_ + 7.0)) * 17.0);
	float blank = step(0.16, ihash(vec2(ln, col_ + 11.0)));
	float wordy = step(0.20, inoise(vec2(id.x * 0.42 + 0.5, ln * 3.0 + col_)));
	float on_ = step(indent, id.x) * step(id.x, len) * blank * wordy;
	float tok = floor(id.x * 0.42 + 0.5);
	float kind_ = ihash(vec2(tok + ln * 3.0, col_));
	vec3 hue = kind_ < 0.25 ? vec3(0.95, 0.35, 0.55) : kind_ < 0.45 ? vec3(0.35, 0.80, 0.95) : kind_ < 0.60 ? vec3(0.95, 0.80, 0.35) : kind_ < 0.75 ? vec3(0.45, 0.90, 0.50) : vec3(0.62, 0.66, 0.74);
	float ch = ihash(id + col_ * 57.0);
	float cor = step(0.975 - 0.02 * heat, ihash(id + floor(T * 6.0) * 13.0 + col_));
	int gl = 32 + int(ch * 25.9);
	if (ch > 0.82) gl = 16 + int(fract(ch * 31.0) * 15.9);
	if (cor > 0.5) gl = int(fract(ch * 97.0 + T) * 63.0);
	vec2 f2 = vec2(mod(mod(px.x, 320.0), cs.x), mod(800.0 - px.y, cs.y));
	ivec2 f = ivec2(f2 * 0.5);
	float ink = step(0.5, texelFetch(font, ivec2((gl % 16) * 6 + min(f.x, 5), (gl / 16) * 8 + min(f.y, 7)), 0).r);
	c = vec3(0.012, 0.014, 0.022);
	c += hue * ink * on_ * 0.34;
	c = mix(c, vec3(1.0, 0.1, 0.35) * ink, cor * blank * 0.8);
	float sel = step(0.94, ihash(vec2(ln, col_ + 21.0 + floor(T * 0.6))));
	c += vec3(0.10, 0.14, 0.30) * sel * step(indent, id.x) * step(id.x, len);
	if (mod(px.x, 320.0) < 2.0) c = vec3(0.06, 0.07, 0.10);
	// memory, spilt: a patch of coloured squares that moves about
	for (int i = 0; i < 3; i++) {
		vec2 o = vec2(ihash(vec2(float(i), floor(T * 0.5))), ihash(vec2(float(i) + 5.0, floor(T * 0.5)))) * vec2(1280.0, 800.0);
		vec2 sz = vec2(60.0 + 200.0 * ihash(vec2(float(i), 3.0 + floor(T * 0.5))), 20.0 + 70.0 * ihash(vec2(float(i), 4.0)));
		vec2 d = abs(px - o);
		if (d.x < sz.x && d.y < sz.y) { vec2 s = floor(px / 10.0); c = 0.5 + 0.5 * cos(6.2832 * (ihash(s + floor(T * 4.0)) + vec3(0.0, 0.33, 0.67))); c *= step(0.35, ihash(s + 3.0)) * 0.55; }
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
