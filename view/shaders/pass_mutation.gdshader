shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
// Paint on film: the line sheet lies a hair beside the colour, both shift a little from frame to frame (twelve a second), grain, brights
// that bleed red into the emulsion, blacks like ink. The well stays sharp.
void fragment() {
	vec2 uv = UV, R = vec2(1280.0, 800.0), px = UV * R;
	float w = in_play(uv, 0.02);
	float st = floor(clock * 12.0);
	vec2 j = (vec2(ph(vec2(st, 1.0)), ph(vec2(st, 2.0))) - 0.5) * vec2(1.1, 0.9) / R * (1.0 - w);
	vec2 off = vec2(0.9, -0.6) / R * (1.0 - 0.85 * w);
	vec3 a = textureLod(TEXTURE, uv + j, 0.0).rgb;
	vec3 b = textureLod(TEXTURE, uv + j + off, 0.0).rgb;
	vec3 c = min(a, mix(a, vec3(a.r, b.g, b.b), 0.8) + 0.02);                     // the colour, a hair off its lines
	vec3 bl = vec3(0.0);                                                         // halation
	for (int i = 0; i < 6; i++) {
		float an = float(i) * 1.0472 + 0.4;
		vec2 d = vec2(cos(an), sin(an)) / R;
		bl += max(textureLod(TEXTURE, uv + d * 5.0, 1.0).rgb - 0.55, 0.0) + 0.6 * max(textureLod(TEXTURE, uv + d * 12.0, 2.0).rgb - 0.55, 0.0);
	}
	float l0 = lum(c);
	c += bl * vec3(0.16, 0.050, 0.040) * (1.0 - 0.75 * w) * (1.0 - smoothstep(0.25, 0.75, l0));
	float l = lum(c);
	vec3 g = mix(vec3(0.010, 0.016, 0.034), vec3(1.04, 0.97, 0.90), smoothstep(0.0, 0.95, l));
	c = mix(c, c * 0.80 + g * l * 0.24 + vec3(0.004, 0.007, 0.012), 1.0 - 0.8 * w);
	float gr = ph(px + st * 37.0) + ph(floor(px * 0.5) + st * 11.0) - 1.0;
	c += gr * (0.030 + 0.030 * sqrt(max(l, 0.0))) * (1.0 - 0.75 * w);
	vec2 sp = vec2(ph(vec2(st, 3.0)), ph(vec2(st, 4.0)));                              // a speck of dust on the sheet
	c = mix(c, vec3(0.85, 0.83, 0.78), smoothstep(0.0022, 0.0012, length((uv - sp) * vec2(1.6, 1.0))) * step(0.82, ph(vec2(st, 5.0))) * (1.0 - w));
	COLOR = vec4(world(c, UV), 1.0);
}
