shader_type canvas_item;
render_mode blend_mix, unshaded;
global uniform float clock;
// The old theme's last picture over the new one, eaten by the incoming theme's way of coming.
global uniform float morph_r;
global uniform vec4 morph_c;
uniform sampler2D snap : filter_linear, repeat_disable;
uniform vec4 well_rect = vec4(0.0);
uniform vec4 wells[8];
uniform int nwells = 0;
uniform float unit = 0.0439;        // a world unit, in heights of the screen
uniform float aspect = 1.6;
uniform int kind = 0;
uniform vec3 col : source_color = vec3(1.0, 0.8, 0.4);
float h21(vec2 p) {                  // in whole numbers: the same at a corner from each side of it
	ivec2 i = ivec2(round(p * 4.0)) + 32768;
	uint n = uint(i.x) * 1597334677u ^ uint(i.y) * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 0xffffu) / 65536.0;
}
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 asp = vec2(aspect, 1.0);
	vec2 uv = UV;
	vec2 d = (uv - morph_c.zw) * asp;
	float R = morph_r * unit;
	float r = length(d);
	vec2 dir = d / (r + 0.0001);
	float e = r - R;                // under 0: the new theme's
	float glow = 0.0, a = 1.0;
	if (kind == 0) {                // liquid: the old picture pushed aside like a skin of water
		e += (vn(d * 7.0 + clock * 0.6) - 0.5) * 0.16 + (vn(d * 21.0) - 0.5) * 0.03;
		uv -= dir / asp * exp(-max(e, 0.0) * 9.0) * 0.05;
		a = smoothstep(0.0, 0.012, e);
		glow = exp(-abs(e) * 45.0);
	} else if (kind == 1) {         // cells: in squares, each flashing as it turns over
		vec2 n = vec2(40.0, 25.0);
		vec2 c = (floor(uv * n) + 0.5) / n;
		e = length((c - morph_c.zw) * asp) - R + (h21(c) - 0.5) * 0.22;
		float w = clamp(e * 9.0, 0.0, 1.0);
		vec2 q = abs(fract(uv * n) - 0.5) * 2.0;
		a = step(max(q.x, q.y), w);
		uv = mix(c, uv, w);
		glow = (1.0 - w) * step(0.001, w) * a;
	} else if (kind == 2) {         // dots of ink
		vec2 g = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * (uv * asp) * 46.0;
		float dd = length(fract(g) - 0.5) * 1.42;
		float w = clamp(e * 4.5 + 0.1, 0.0, 1.1);
		a = step(dd, w);
		glow = (1.0 - smoothstep(0.0, 0.1, abs(dd - w))) * step(0.02, w) * step(w, 0.99) * 0.6;
	} else if (kind == 3) {         // torn bands
		float row = floor(uv.y * 44.0);
		float hh = h21(vec2(row, floor(clock * 24.0)));
		e += (h21(vec2(row, 3.0)) - 0.5) * 0.3;
		float near = exp(-max(e, 0.0) * 6.0);
		uv.x += (hh - 0.5) * 0.25 * near * step(0.45, hh);
		a = step(0.0, e);
		glow = near * step(0.8, hh) * 0.7;
	} else if (kind == 4) {         // it burns through
		e += (vn(d * 9.0) + 0.5 * vn(d * 19.0) + 0.25 * vn(d * 41.0) - 0.87) * 0.24;
		a = smoothstep(0.0, 0.006, e);
		glow = exp(-max(e, 0.0) * 70.0) * 1.5;
	} else if (kind == 5) {         // strokes of a brush
		float ang = floor(atan(d.y, d.x) * 14.0 + vn(d * 3.0) * 2.0);
		e += (h21(vec2(ang, 1.0)) - 0.5) * 0.36 + (vn(vec2(atan(d.y, d.x) * 90.0, r * 3.0)) - 0.5) * 0.10;
		uv -= dir / asp * exp(-max(e, 0.0) * 16.0) * 0.03;
		a = smoothstep(0.0, 0.015, e);
		glow = exp(-abs(e) * 60.0) * 0.4;
	} else if (kind == 6) {         // a scan, top to bottom
		float sc = fract(uv.y * 100.0);
		e = (uv.y + 0.05) * 1.25 - R * 0.95 + sc * 0.05;
		uv.x += sin(uv.y * 160.0 + clock * 30.0) * 0.008 * exp(-max(e, 0.0) * 8.0);
		a = step(0.0, e);
		glow = exp(-abs(e) * 30.0);
	} else {                        // pieces that fall away
		vec2 n = vec2(19.2, 12.0);
		vec2 id = floor(uv * n + vec2(0.5 * mod(floor(uv.y * n.y), 2.0), 0.0));
		float t = clamp((R - length((id / n - morph_c.zw) * asp) + (h21(id) - 0.5) * 0.15) * 2.6, 0.0, 1.0);
		vec2 q = fract(uv * n + vec2(0.5 * mod(floor(uv.y * n.y), 2.0), 0.0)) - 0.5;
		float s = 1.0 - t;
		a = step(max(abs(q.x), abs(q.y)), 0.5 * s + 0.001);
		uv.y -= t * t * 0.12;
		glow = t * a * 0.8;
	}
	vec2 w = max(well_rect.xy - UV, UV - well_rect.zw);
	float out_ = smoothstep(-0.002, 0.006, max(w.x, w.y));
	for (int i = 0; i < nwells; i++) {
		vec2 q = max(wells[i].xy - UV, UV - wells[i].zw);
		out_ = min(out_, smoothstep(-0.002, 0.006, max(q.x, q.y)));
	}
	vec3 c = texture(snap, uv).rgb;
	c = mix(c, col * 1.2, clamp(glow, 0.0, 1.0) * 0.85);
	COLOR = vec4(c, a * out_);
}
