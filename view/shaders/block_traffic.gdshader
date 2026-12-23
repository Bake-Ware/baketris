shader_type spatial;
render_mode cull_back, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
#include "traffic_veh.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a its place in its piece
varying flat vec4 way_;       // xy which way it goes, z where on it this square's middle is, w a seed
varying flat vec4 lt_;
#define turn lt_.z
#define what int(lt_.w)      // which vehicle
#define lim lt_.xy      // how far it goes, back and front
varying flat vec4 sig;        // what of its lamps is on
varying vec4 op_;
#define op op_.xyz
#define part op_.w      // 0 the road below, 1 the vehicle
// Every piece a bit of a jam seen from above: a bendy bus, a camper, four taxis, or two that stand bumper to bumper: vans, open cars with a dog
// at the wheel, farmers' lorries, breakdown lorries. One whose other half has gone is a small car. They brake when something lands. A cleared
// row blows its horns, and it opens from its two ends: away they go.
global uniform vec4 gust;     // x a thing has landed (1, going), yz where

vec2 side(int s) { return vec2(s == 8 ? 1.0 : (s == 4 ? -1.0 : 0.0), s == 1 ? 1.0 : (s == 2 ? -1.0 : 0.0)); }
vec2 on_it(vec2 p) {
	if (what == 1) return vec2(p.y, -p.x) + way_.xy;
	return vec2(dot(p, way_.xy) + way_.z, dot(p, vec2(-way_.y, way_.x)));
}
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	ivec3 plc = block_place(inst.a);
	vec3 mid = MODEL_MATRIX[3].xyz;
	int own = int(bk.y + 0.5) & 15;
	int n = (own & 1) + ((own >> 1) & 1) + ((own >> 2) & 1) + ((own >> 3) & 1);
	float sd = bk_who == 1 || bk_who == 2 ? float(bk_kind) * 1.7 : floor(inst.a * 64.0) * 0.37 + mid.x * 0.71 + mid.y * 1.33;
	bool pre = (own & plc.y) != 0;
	int to = plc.x == 2 ? own & ~plc.y : plc.y;                // the side its other half is on
	bool two = plc.x == 2 ? (to == 1 || to == 2 || to == 4 || to == 8) : pre;
	lt_.w = 7.0;
	vec2 f = side(plc.y);
	if (plc.x == 0) f = -f;
	way_ = vec4(f, 0.0, sd);
	lim = vec2(-0.455, 0.455);
	if (n == 0) {
		way_.xy = vec2(0.0, 1.0);
		if (bk_kind == 2) lt_.w = 2.0;
	} else if (bk_kind == 1 && n == 2) {                          // the camper: where in its square of four
		lt_.w = 1.0;
		way_.xy = vec2(bk_has(bk.y, 1) ? -0.5 : 0.5, bk_has(bk.y, 8) ? 0.5 : -0.5);
		lim = vec2(-0.93, 0.93);
	} else if (bk_kind == 0) {
		lt_.w = 0.0;
		way_.z = 1.5 - float(plc.x);
		bool ef = !bk_has(bk.y, f.x > 0.5 ? 8 : f.x < -0.5 ? 4 : f.y > 0.5 ? 1 : 2), er = !bk_has(bk.y, f.x > 0.5 ? 4 : f.x < -0.5 ? 8 : f.y > 0.5 ? 2 : 1);
		lim = vec2(er ? way_.z - 0.46 : -9.0, ef ? way_.z + 0.46 : 9.0);
	} else if (bk_kind == 2) lt_.w = 2.0;
	else if (two) {
		lt_.w = float(bk_kind == 1 ? 3 : bk_kind);
		bool first = plc.x == 0 || plc.x == 2;
		f = first ? -side(to) : side(to);
		way_ = vec4(f, first ? 0.5 : -0.5, sd);
		lim = vec2(-0.945, 0.945);
	}
	float sg = mid.x < 0.0 ? -1.0 : 1.0;
	if (dying > 0.5) { way_ = vec4(sg, 0.0, 0.0, sd); lim = vec2(-0.455, 0.455); lt_.w = float(bk_kind == 2 ? 2 : 7); }
	// lamps: some of them want to get out, all brake when something comes down on them
	float t = clock * 1.45 + sd * 0.61, want = step(0.62, fract(sd * 0.273 + floor(clock * 0.11 + sd * 0.13) * 0.37));
	float bl = step(fract(t), 0.5) * want;
	bool left = fract(sd * 0.57) < 0.5;
	float near = gust.x * exp(-0.09 * dot(mid.xy - gust.yz, mid.xy - gust.yz));
	sig = vec4(left ? bl : 0.0, left ? 0.0 : bl, clamp(near * 1.6, 0.0, 1.0), clamp(0.15 + mood.y * 0.5 + (heat - 1.6) * 0.8, 0.0, 1.0));
	float k = bk2.y;
	if (dying > 0.5) sig = vec4(vec2(step(fract(k * 11.0), 0.55)), 0.0, step(fract(k * 9.0 + 0.1), 0.6));
	if (piece > 0.9) sig = vec4(0.0, 0.0, 0.0, 1.0);
	part = UV2.x;
	vec3 v = VERTEX;
	if (part < 0.5) {
		if (abs(v.x) > 0.4 && bk_has(bk.y, v.x > 0.0 ? 8 : 4)) v.x = sign(v.x) * 0.5;
		if (abs(v.y) > 0.4 && bk_has(bk.y, v.y > 0.0 ? 1 : 2)) v.y = sign(v.y) * 0.5;
	} else {
		vec3 c, e; float gl;
		v.z = vehicle(on_it(v.xy), lim, what, vec3(0.5), sd, vec4(0.0), 0.01, c, e, gl) * 1.05 - 0.17;
	}
	op = v;
	if (dying > 0.5) {
		if (part < 0.5) v *= 1.0 - smoothstep(0.10, 0.30, k);
		else {
			float hop = abs(sin(clamp(k / 0.20, 0.0, 1.0) * 6.2832)) * 0.13;                  // honk, honk
			v.xy *= 1.0 + hop * 0.6;
			v.z += hop * 1.2;
			float g = max(k - 0.20 - 0.052 * (4.5 - abs(mid.x)), 0.0), r = bk_h(mid.x * 0.37 + mid.y * 0.61);
			float far = 34.0 * g * g + 2.0 * g;
			float nose = smoothstep(0.0, 0.05, g) * smoothstep(0.30, 0.08, g);
			v.z += v.x * sg * 0.45 * nose + 0.9 * smoothstep(0.0, 0.10, g);
			float a = (0.45 * sin(g * 19.0 + r * 6.0)) * exp(-g * 5.0) * smoothstep(0.0, 0.04, g);
			v.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * v.xy;
			v.x += sg * far;
			v.y += 0.35 * sin(g * 12.0 + r * 6.0) * smoothstep(0.0, 0.1, g) + (r - 0.5) * 5.0 * g * g;
		}
	} else if (part > 0.5) v.z += 0.05 * near * sin(clock * 38.0 + sd);
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = vec3(0.0, 0.0, 1.0);
	bk_light.a = 0.0;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, vec3(0.0, 0.3, 0.95), step(0.9, piece));
}
void fragment() {
	vec3 col = inst.rgb, c, e = vec3(0.0);
	float px = fwidth(op.x) + fwidth(op.y), gl = 0.0;
	vec3 c1, e1; float g1;
	if (part < 0.5) {                                        // the road, in its own colour: calm, darker where another begins
		vec2 w = op.xy + bk_org.xy;
		c = col * (0.40 + 0.07 * vnoise(w * 9.0));
		vec3 bq = block_in(op);
		c *= mix(0.25, 1.0, smoothstep(0.485, 0.445, max(abs(bq.x), abs(bq.y))));
		if (op.z > -0.3) {
			float sh = vehicle(on_it(op.xy + vec2(-0.045, 0.060)), lim, what, col, way_.w, sig, px, c1, e1, g1);
			c *= 1.0 - 0.55 * smoothstep(0.0, 0.05, sh);
		} else c = col * 0.30;
	} else {
		vec2 q = on_it(op.xy);
		float s = 0.007 + px * 0.35;
		float h = vehicle(q, lim, what, col, way_.w, sig, px, c, e, gl);
		if (h < 0.012) discard;
		vec3 c2, e2; float g2;
		float hx = vehicle(on_it(op.xy + vec2(s, 0.0)), lim, what, col, way_.w, sig, px, c1, e1, g1), hy = vehicle(on_it(op.xy + vec2(0.0, s)), lim, what, col, way_.w, sig, px, c2, e2, g2);
		vec2 g = clamp(vec2(h - hx, h - hy) / s, vec2(-3.0), vec2(3.0));
		vec3 n = normalize(vec3(g * 0.62, 1.0));
		c = (c * 2.0 + c1 + c2) * 0.25;
		float lam = dot(n, normalize(vec3(-0.42, 0.66, 0.62)));
		c *= 0.42 + 0.72 * smoothstep(-0.35, 0.95, lam);
		float sp = pow(max(dot(n, normalize(vec3(-0.30, 0.48, 0.83))), 0.0), 30.0);
		vec2 w = op.xy + bk_org.xy;
		float sheen = smoothstep(0.35, 0.0, abs(fract((w.x * 0.35 + w.y) * 0.16 - clock * 0.05 - heat_t * 0.015) - 0.5) - 0.06);          // clouds go over their roofs
		c += (vec3(0.85, 0.92, 1.0) * 0.16 + col * 0.18) * gl * sp + col * 0.05 * gl * sheen;
		c += col * vec3(0.7, 0.8, 1.0) * 0.16 * smoothstep(0.3, 1.0, -lam + 0.4);
	}
	c += e;
	c *= 1.0 + 0.10 * piece + 0.03 * heat * beat;
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) {
		float f = fbm((op.xy + bk_org.xy) * 2.6 + vec2(0.0, -clock * 3.0));
		c = mix(c, mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.72, 0.2), f) * (0.5 + 1.1 * f) * (1.0 + 0.3 * sin(clock * 14.0)), ar * 0.72);
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = c, emi = vec3(0.0);
	block_end(alb, emi, vec3(op.xy, 0.5), vec3(0.0, 0.0, 1.0));
	ALBEDO = alb + emi;
}
