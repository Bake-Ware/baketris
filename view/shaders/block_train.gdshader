shader_type spatial;
render_mode cull_back, fog_disabled;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
#include "relief.gdshaderinc"
#include "train_car.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a a seed
varying flat float turn;
varying vec3 op;
varying vec3 on;
varying flat vec4 way_;       // xy which way this one goes, z what it is, w how far its wheels have turned
// Every piece a little train: an engine at its head and three of its colour's wagons coupled on behind, up and down and round the corners.
// A cleared row is a train of its own: the engine takes up the slack, wagon by wagon, and it goes, faster and faster, and off the rails.
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	RELIEF_AXES;
	vec3 at = MODEL_MATRIX[3].xyz;
	turn = morph_glow(at);
	ivec3 pl = block_place(inst.a);
	bool loose = bk.y < 0.5 && pl.x == 0 && pl.y == 1;                 // (one that never was of a train)
	vec2 f = pl.y == 1 ? vec2(0.0, 1.0) : pl.y == 2 ? vec2(0.0, -1.0) : pl.y == 4 ? vec2(-1.0, 0.0) : vec2(1.0, 0.0);
	if (pl.x == 0) f = -f;                                              // (the head knows where the next one is)
	if (loose) f = vec2(fract(inst.a * 37.0) < 0.5 ? -1.0 : 1.0, 0.0);
	float roll = heat_t * 1.6 + clock * 0.25 * float(bk_who == 1) * 12.0;
	float what = pl.x == 0 && !loose ? 7.0 : float(bk_kind);
	VERTEX = block_weld(VERTEX, op);
	if (dying > 0.5) {
		float dir = mod(floor(at.y), 2.0) < 0.5 ? 1.0 : -1.0;
		float ord = (4.5 - at.x * dir) / 10.0;                           // 0 the first, 1 the last
		float t = max(bk2.y * 1.05 - 0.12 * ord - 0.03, 0.0);
		float go = 17.0 * t * t * (1.0 + 0.5 * t);
		float x = at.x * dir + go, off = max(x - 6.4, 0.0);                 // past the frame it has no rails any more
		float r1 = bk_h(at.x * 0.37 + at.y * 0.11), r2 = bk_h(at.x * 0.73 + at.y * 0.29);
		f = vec2(dir, 0.0);
		roll += go * 6.0;
		if (ord < 0.06) what = 7.0;
		vec3 v = VERTEX * (1.0 - smoothstep(0.86, 1.0, bk2.y));
		mat3 m = bk_rot(vec3(0.0, 0.0, 1.0), -dir * off * (0.35 + 0.5 * r1)) * bk_rot(normalize(vec3(r1 - 0.3, r2, 0.2)), off * 0.45);
		m = m * bk_rot(vec3(0.0, 0.0, 1.0), 0.05 * sin(t * 60.0 + at.x) * step(0.001, t));
		v = m * v;
		bn = normalize(m * bn);
		VERTEX = v + vec3(dir * go, off * (0.5 + 1.0 * r2) - 0.05 * off * off + 0.03 * abs(sin(go * 7.0)), 0.75 * smoothstep(0.0, 0.10, t) + off * (0.25 + 0.4 * r1));
	}
	way_ = vec4(f, what, roll);
	VERTEX = morph_shape(VERTEX, at);
	NORMAL = bn;
	bk_light.a = CUSTOM1.x * dying;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}
void fragment() {
	vec3 col = inst.rgb;
	float sd = floor(inst.a * 57.0) * 0.37 + bk_org.x * 0.7 + bk_org.y * 1.3;
	if (bk_who == 1 || dying > 0.5) sd = float(bk_kind);
	vec2 tq = face_uv(op + bk_org, on);
	float front = step(0.6, on.z);
	vec2 p = op.xy;
	vec2 f = way_.xy;
	vec2 u = abs(f.x) > 0.5 ? vec2(0.0, 1.0) : vec2(-f.y, 0.0);            // its wheels are below, or on the right hand as it climbs
	vec2 q = vec2(dot(p, f), dot(p, u));
	int k = int(way_.z + 0.5);
	vec3 c, c_;
	float gl, em, g_, e_;
	float e = 0.007 + fwidth(op.x) * 0.45;
	float h = car(q, k, col, way_.w, sd, c, gl, em);
	float hx = car(q + vec2(e, 0.0), k, col, way_.w, sd, c_, g_, e_), hy = car(q + vec2(0.0, e), k, col, way_.w, sd, c_, g_, e_);
	vec2 s = -clamp(vec2(hx - h, hy - h) / e * 0.055, vec2(-1.2), vec2(1.2));
	vec2 lean = f * s.x + u * s.y;
	c *= 0.55 + 0.45 * smoothstep(0.1, 0.8, h);
	// what couples it to the next: two buffers and a hook, wherever they meet
	vec2 a = abs(p);
	bool wx = bk_has(bk.y, p.x > 0.0 ? 8 : 4), wy = bk_has(bk.y, p.y > 0.0 ? 1 : 2);
	float along = -1.0, across = 0.0;
	if (wx && a.x > a.y) { along = 0.5 - a.x; across = p.y; }
	else if (wy && a.y >= a.x) { along = 0.5 - a.y; across = p.x; }
	if (along >= 0.0 && along < 0.080 && abs(across) < 0.23) {
		float b1 = abs(abs(across) - 0.165) - (along < 0.018 ? 0.050 : 0.026), b2 = abs(across) - (along < 0.040 ? 0.040 : 0.024);
		float b = min(b1, b2);
		if (b < 0.0) { c = b2 < b1 ? vec3(0.80, 0.48, 0.12) : vec3(0.42, 0.43, 0.46); gl = 1.2; em = 0.0; lean = (abs(f.x) > 0.5 == (wx && a.x > a.y) ? u : f) * 0.5 * sign(b + 0.012); }
		else if (b < 0.022) { c *= 0.35; em *= 0.4; }
	}
	vec3 n = normalize(vec3(lean, 1.0));
	if (front < 0.5) {                                                // its roof, its ends
		c = col * (0.42 + 0.25 * step(0.5, on.y)) * (0.8 + 0.3 * vnoise(tq * 7.0));
		c *= 1.0 - 0.6 * step(0.46, abs(fract(op.z * 3.0) - 0.5)) ;
		gl = 0.5; em = 0.0; n = on;
	} else NORMAL = RELIEF(n);
	vec3 l1 = normalize(vec3(-0.40, 0.62, 0.95));
	float sp = pow(max(dot(n, l1), 0.0), 42.0);
	float fl = 0.88 + 0.12 * vnoise(vec2(clock * 3.0, sd));
	vec3 EMI = c * (0.17 + 0.05 * heat * beat * 0.5) + vec3(1.0, 0.92, 0.78) * gl * sp * 0.42 + c * em * fl * (0.75 + 0.28 * heat + 0.3 * mood.w);
	vec3 ALB = c;
	ROUGHNESS = mix(0.8, 0.3, clamp(gl, 0.0, 1.0));
	SPECULAR = mix(0.2, 0.6, clamp(gl, 0.0, 1.0));
	if (heat > 1.0 && front > 0.5) EMI += vec3(1.0, 0.45, 0.08) * smoothstep(-0.36, -0.47, q.y) * (heat - 1.0) * 0.45 * step(0.55, vnoise(vec2(q.x * 26.0 + heat_t * 9.0, clock * 11.0)));     // sparks under the wheels
	block_fire(ALB, EMI, tq, sd, smoothstep(0.3, 0.5, max(a.x, a.y)), armed * step(0.9, piece));
	EMI += col * piece * 0.10;
	EMI = mix(EMI, inst.rgb * 1.6 + 0.35, turn * 0.8);
	block_even(ALB, EMI);
	block_end(ALB, EMI, op, on);
	ALBEDO = ALB;
	EMISSION = EMI;
}
