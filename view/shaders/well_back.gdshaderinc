// the wall behind the stack: solid (well_back) or, where the place is meant to be seen through it, glass (well_glass)
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
global uniform vec4 piece_at;
global uniform vec4 piece_col;
global uniform vec4 boom_at;
global uniform vec4 boom_col;
uniform vec4 base : source_color = vec4(0.01, 0.012, 0.02, 0.82);
uniform vec3 thru = vec3(0.0);     // what would show through it, evenly (linear): a wall, not glass, hides the place behind it from being drawn
uniform vec3 line : source_color = vec3(0.2, 0.25, 0.35);
uniform float line_w = 0.035;
uniform int style = 0;            // 0 grid lines, 1 dots at the corners, 2 columns only
uniform sampler2D field : source_color, filter_linear, repeat_disable;      // the stack in front (WellField)
uniform float pale = 0.0;         // 1: a light wall
uniform vec4 guide = vec4(0.0);   // the columns the falling piece is over: from, to, down to, how strong
uniform vec4 scorch = vec4(0.0);  // a blast's burn: where, how big, how black
uniform vec4 scorch2 = vec4(0.0); // a smash's: from, to (across), -, how black
uniform vec3 ember : source_color = vec3(1.0, 0.35, 0.08);
uniform float glow_hot = 0.0;     // the burn still glowing
varying vec3 wp;
varying vec2 world_xy;
void vertex() {
	wp = VERTEX;
	world_xy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy;
}
void fragment() {
	float edge_glow = 0.0;
	if (role != 0.0) {                          // a front, frayed, between one theme's and the other's
		float f = morph_r - distance((wp.xy + vec2(0.0, 10.0)), morph_c.xy) - 1.7 + (vnoise(wp.xy * 1.3) - 0.5) * 1.6;
		if (f * role < 0.0) discard;
		edge_glow = exp(-abs(f) * 3.0);
	}
	vec2 p = wp.xy + vec2(5.0, 10.0);           // cells, from the floor's left end
	vec2 g = abs(fract(p + 0.5) - 0.5);
	float l = 0.0;
	if (style == 0) l = max(smoothstep(line_w, 0.0, g.x), smoothstep(line_w, 0.0, g.y));
	if (style == 1) l = smoothstep(line_w * 2.4, line_w, max(g.x, g.y));
	if (style == 2) l = smoothstep(line_w, 0.0, g.x) + 0.35 * smoothstep(line_w, 0.0, g.y);
	float rise = smoothstep(14.0, 0.0, wp.y);
	// the piece's own columns: where it is going, without having to look for it
	float over = step(guide.x, p.x) * step(p.x, guide.y) * smoothstep(guide.z - 0.2, guide.z + 0.6, p.y) * step(p.y, piece_at.w) * guide.w;
	vec3 c = base.rgb + line * l * (0.55 + 0.35 * heat * 0.5 + 0.35 * beat * heat * 0.4) * (1.0 + over * 0.8);
	c += mix(line, vec3(1.0, 0.25, 0.05), armed) * rise * (0.02 + 0.03 * heat + 0.05 * armed * (0.6 + 0.4 * sin(clock * 9.0)));
	c = mix(c, c + mix(piece_col.rgb, vec3(dot(piece_col.rgb, vec3(0.33))), 0.45) * mix(0.026, -0.07, pale), over * (1.0 - 0.7 * smoothstep(guide.z, guide.z + 12.0, p.y)));
	// the stack stands in front of it: its shadow, and its colour thrown back
	vec2 tx = vec2(12.0, 24.0);
	float cov = texture(field, (p + vec2(1.05, 1.42)) / tx).a;
	vec4 near = texture(field, (p + vec2(1.0, 0.55)) / tx) * 0.6 + texture(field, (p + vec2(1.0, 1.0)) / tx) * 0.4;
	c *= 1.0 - mix(0.62, 0.30, pale) * smoothstep(0.05, 0.85, cov);
	c += near.rgb * near.a * mix(0.055, -0.03, pale);
	// what the last blast left on it, going as the pieces come
	float burn = 0.0;
	if (scorch.w > 0.0) {
		vec2 d = p - scorch.xy;
		float n = fbm(p * 0.7) * 0.8 + 0.35 * vnoise(vec2(atan(d.y, d.x) * 5.0, 3.0));
		burn = smoothstep(1.0, 0.15, length(d * vec2(1.0, 0.8)) / scorch.z + (n - 0.55) * 0.9) * scorch.w;
	}
	if (scorch2.w > 0.0) {
		float n = fbm(vec2(p.x * 1.6, p.y * 0.35));
		float dx = max(scorch2.x - p.x, p.x - scorch2.y);
		burn = max(burn, smoothstep(0.9, -0.3, dx + (n - 0.5) * 1.6) * scorch2.w);
	}
	if (burn > 0.0) c = mix(c, mix(vec3(0.012, 0.010, 0.010), base.rgb * 0.42, pale) * (vnoise(p * 9.0) * 0.5 + 0.5), burn * 0.86);
	if (glow_hot > 0.01 && burn > 0.0) {                         // and its cracks still glowing
		float cr = abs(vnoise(p * 1.7) + 0.5 * vnoise(p * 4.3) - 0.75);
		c += ember * burn * glow_hot * (0.05 + 0.85 * exp(-cr * cr * 700.0) * (0.6 + 0.4 * vnoise(p * 2.0 + clock)));
	}
	// a blast lights it
	if (boom_at.w > 0.001) {
		vec2 d = boom_at.xy - world_xy;
		c += (c * 1.6 + 0.05) * boom_col.rgb * boom_at.w * 0.5 / (1.0 + dot(d, d) * 0.03);
	}
	c += line * edge_glow * 1.5;
#ifdef GLASS
	ALBEDO = c;
	ALPHA = max(base.a, burn);
#else
	ALBEDO = c * mix(base.a, 1.0, burn) + thru * (1.0 - burn);
#endif
}
