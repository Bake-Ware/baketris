// what the full-screen passes share
global uniform float heat;
global uniform float beat;
global uniform float armed;
global uniform float clock;
global uniform float heat_t;
float ph(vec2 p) {
	ivec2 i = ivec2(floor(p)) + 32768;
	uint n = uint(i.x) * 1597334677u ^ uint(i.y) * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 0xffffu) / 65536.0;
}
global uniform sampler2D noise_tex : repeat_enable, filter_linear;
float pn(vec2 p) {                     // (ph's numbers in a texture: tools/make_noise.py)
	vec2 i = floor(p), f = p - i;
	return textureLod(noise_tex, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).g;
}
float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
// 4x4 ordered dither, -0.5..0.5
float bayer(vec2 p) {
	ivec2 i = ivec2(int(p.x) & 3, int(p.y) & 3);
	int m = i.x ^ i.y;
	int v = ((m & 1) << 3) | ((i.y & 1) << 2) | ((m & 2)) | ((i.y & 2) >> 1);
	return (float(v) + 0.5) / 16.0 - 0.5;
}
// a cell's colour, from four places in it (thin lines stay)
vec3 cell(sampler2D t, vec2 at, vec2 sz) {
	vec2 o = sz * 0.24;
	return 0.25 * (textureLod(t, at + o, 0.0).rgb + textureLod(t, at - o, 0.0).rgb + textureLod(t, at + vec2(o.x, -o.y), 0.0).rgb + textureLod(t, at + vec2(-o.x, o.y), 0.0).rgb);
}
// 1 in the well (and a little round it), 0 elsewhere
uniform vec4 well = vec4(0.36, 0.05, 0.64, 0.97);
uniform vec4 wells[8];                 // a table's wells (nwells of them): then these, not well
uniform int nwells = 0;
float in_well(vec2 uv, float soft) {
	if (nwells > 0) {
		float k = 0.0;
		for (int i = 0; i < nwells; i++) {
			vec2 d = max(wells[i].xy - uv, uv - wells[i].zw) * vec2(1.6, 1.0);
			k = max(k, 1.0 - smoothstep(0.0, soft, max(d.x, d.y)));
		}
		return k;
	}
	vec2 d = max(well.xy - uv, uv - well.zw) * vec2(1.6, 1.0);
	return 1.0 - smoothstep(0.0, soft, max(d.x, d.y));
}
// ... and in the panels beside it
uniform vec4 hold_r = vec4(0.0);
uniform vec4 next_r = vec4(0.0);
uniform vec4 score_r = vec4(0.0);
uniform vec4 stand_r = vec4(0.0);
uniform vec4 best_r = vec4(0.0);
uniform vec4 meter = vec4(-1.0);       // the energy meter's lower and upper end, and half its width
uniform float meter_w = 0.0;
float in_r(vec4 r, vec2 uv) {
	vec2 a = max(r.xy - uv, uv - r.zw);
	return step(max(a.x, a.y), 0.0);
}
float in_plates(vec2 uv) {
	return max(max(in_r(hold_r, uv), in_r(next_r, uv)), max(in_r(score_r, uv), max(in_r(stand_r, uv), in_r(best_r, uv))));
}
float in_play(vec2 uv, float soft) {
	return max(in_well(uv, soft), in_plates(uv));
}

// -- the place round the well, last of all (every theme's pass ends here) --------------------
// It gives way to the game: near the well it lies in haze, its brights held down, so that the eye goes
// to the stack; it darkens before a blast, is lit by it, and knows how the game goes.
global uniform vec4 mood;              // danger, level (0..1), the held breath, a clear
global uniform vec4 boom_uv;           // a blast: where (0..1), how far its front has come, how bright
global uniform vec4 boom_col;
uniform vec4 haze = vec4(0.03, 0.035, 0.05, 0.42);     // what it fades to near the well, and how much
uniform vec4 grade = vec4(0.30, 0.70, 0.30, 1.0);      // near the well: colour taken out, how bright the brights stay; corners; the moods' strength
uniform vec3 dusk = vec3(0.80, 0.74, 1.02);            // the light when the level is high
uniform vec4 fear = vec4(1.0, 0.42, 0.34, 1.0);        // the light when the stack is near the top, and how strong
// how far outside the well (or the nearest of a table's) a place is, in blocks
float well_far(vec2 uv) {
	if (nwells > 0) {
		float k = 1000.0;
		for (int i = 0; i < nwells; i++) {
			vec2 z = max(wells[i].zw - wells[i].xy, vec2(0.0001));
			vec2 d = max(wells[i].xy - uv, uv - wells[i].zw) * vec2(15.6, 20.8) / z;
			k = min(k, max(d.x, d.y));
		}
		return k;
	}
	vec2 z = max(well.zw - well.xy, vec2(0.0001));
	vec2 d = max(well.xy - uv, uv - well.zw) * vec2(10.1, 20.6) / z;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}
vec3 world(vec3 c, vec2 uv) {
	float d = well_far(uv);
	float out_ = smoothstep(0.18, 0.55, d);                        // (its frame and the meter are its own)
	if (out_ > 0.0 && nwells == 0) {
		out_ *= 1.0 - in_plates(uv);
		vec2 a = uv - meter.xy, b = meter.zw - meter.xy;               // the meter
		float at = clamp(a.y / min(b.y, -0.0001), 0.0, 1.0);
		out_ *= 1.0 - smoothstep(meter_w * 1.25, meter_w * 0.95, abs(a.x - b.x * at)) * step(meter.w, uv.y) * step(uv.y, meter.y);
	}
	if (out_ <= 0.0) c *= 1.0 - 0.30 * mood.z * step(0.0, d);     // (the well and the plates, more than half of an upright phone: no more than this)
	else {
	vec3 w = c;
	float near = exp(-max(d, 0.0) / 4.2);
	float l = lum(w);
	// depth: the colour goes out of it and the brights come down, most beside the well
	w = mix(w, vec3(l), grade.x * (0.12 + 0.88 * near));
	float top = mix(1.0, grade.y, 0.25 + 0.75 * near);
	float over = max(l - top * 0.55, 0.0);
	w *= (l - over + over * top * 0.45 / (over + top * 0.45)) / max(l, 0.001);
	w = mix(w, haze.rgb, haze.a * (0.05 + 0.95 * near) * (1.0 - 0.55 * smoothstep(0.25, 0.8, l)));      // (what is light goes darker in its own colour, not grey)
	float li = smoothstep(0.25, 0.8, l);
	w *= 1.0 - haze.a * near * 0.20 * li;
	w *= 1.0 - (0.30 - 0.17 * li) * exp(-max(d - 1.0, 0.0) * 0.45);              // the well stands in front of it: its shadow
	vec2 q = uv - 0.5;
	w *= 1.0 - grade.z * smoothstep(0.25, 0.95, dot(q, q) * 2.6);
	// how the game goes
	float m = grade.w;
	w *= mix(vec3(1.0), dusk, mood.y * m);
	float edge = smoothstep(0.12, 0.62, dot(q, q) * 1.9);
	w = mix(w, vec3(lum(w)) * fear.rgb, mood.x * m * fear.a * (0.30 + 0.45 * edge));
	w += max(fear.rgb - 0.36, 0.0) * 0.46 * mood.x * m * fear.a * edge * (0.75 + 0.25 * sin(clock * 4.2));
	w *= 1.0 - 0.62 * mood.z;
	w *= 1.0 + 0.16 * mood.w;
	c = mix(c * (1.0 - 0.30 * mood.z * step(0.0, d)), w, out_);
	}
	if (boom_uv.w > 0.0) {                                       // the light of a blast, on everything
		vec2 z = max(well.zw - well.xy, vec2(0.0001));
		vec2 e = (uv - boom_uv.xy) * vec2(10.1, 20.6) / z * (nwells > 0 ? 0.4 : 1.0);
		float r = length(e);
		float reach = smoothstep(boom_uv.z * 40.0 + 6.0, boom_uv.z * 40.0 - 6.0, r);
		float k = boom_uv.w * reach / (1.0 + r * r * 0.014);
		vec3 bc = sqrt(boom_col.rgb);
		c = 1.0 - (1.0 - clamp(c, 0.0, 1.0)) * exp(-bc * k * (0.03 + 2.1 * lum(c)) * (0.22 + 0.78 * out_));
	}
	return c;
}
