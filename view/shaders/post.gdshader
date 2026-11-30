shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float crt = 0.0;
uniform float wave = -1.0;        // the kaboom's ring: 0..1 as it goes, under 0 none
uniform vec2 wave_at = vec2(0.5);
uniform float wave_k = 1.0;
uniform float flash = 0.0;
uniform vec3 flash_col : source_color = vec3(1.0);
uniform float aberr = 0.0;
uniform float vignette = 0.25;
uniform sampler2D snap : filter_linear, repeat_disable;   // the old theme's last frame
uniform float snap_k = 0.0;
uniform vec4 well_rect = vec4(0.0);
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 asp = vec2(1.6, 1.0);
	if (crt > 0.0) {
		vec2 c = uv * 2.0 - 1.0;
		c *= 1.0 + crt * 0.028 * dot(c.yx, c.yx);
		uv = c * 0.5 + 0.5;
	}
	if (wave >= 0.0) {
		vec2 d = (uv - wave_at) * asp;
		float r = length(d);
		float ring = exp(-(r - wave * 1.5) * (r - wave * 1.5) * 100.0) * (1.0 - wave);
		uv -= normalize(d + 0.0001) / asp * ring * 0.032 * wave_k;
	}
	vec3 col;
	float ab = aberr * 0.006 + crt * 0.0007;
	if (ab > 0.0) {
		vec2 o = (uv - 0.5) * ab * 2.0;
		col = vec3(texture(screen, uv + o).r, texture(screen, uv).g, texture(screen, uv - o).b);
	} else {
		col = texture(screen, uv).rgb;
	}
	if (crt > 0.0) {
		float ln = 0.86 + 0.14 * sin(SCREEN_UV.y * 800.0 * 1.5707963);
		float px = mod(floor(FRAGCOORD.x), 3.0);
		vec3 mask = vec3(px == 0.0 ? 1.08 : 0.94, px == 1.0 ? 1.08 : 0.94, px == 2.0 ? 1.08 : 0.94);
		float inb = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
		col *= mix(vec3(1.0), ln * mask * 1.10, crt) * inb;
		col *= 1.0 + 0.012 * sin(TIME * 55.0) * crt;
	}
	vec2 v = SCREEN_UV - 0.5;
	col *= 1.0 - vignette * smoothstep(0.25, 0.95, dot(v, v) * 2.6);
	col = mix(col, flash_col, clamp(flash, 0.0, 1.0));
	if (snap_k > 0.0) {
		// over the surroundings only: never over the well, and a slanted edge runs across as it goes
		vec2 d = max(well_rect.xy - SCREEN_UV, SCREEN_UV - well_rect.zw);
		float out_ = smoothstep(-0.004, 0.012, max(d.x, d.y));
		float run = (abs(SCREEN_UV.x - 0.5) * 2.0 + SCREEN_UV.y * 0.25) / 1.25;
		float k = smoothstep(0.0, 0.25, run * 0.8 - (1.0 - snap_k) * 1.15 + 0.35);
		col = mix(col, texture(snap, SCREEN_UV).rgb, out_ * k);
		col += vec3(1.0, 0.9, 0.7) * out_ * k * (1.0 - k) * 0.6;
	}
	COLOR = vec4(col, 1.0);
}
