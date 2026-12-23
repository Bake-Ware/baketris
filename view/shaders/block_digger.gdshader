shader_type spatial;
render_mode cull_back, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a a seed
varying flat float turn;
varying flat float midx;
varying vec3 op;
varying vec3 on;
varying float lump;           // how far it bulges here
// Earth, as it is tipped out: red clay, blue broken stone, yellow sand, green river pebbles, purple slate, black soil with grass and roots,
// orange clods. Every corner is moved by one field over the whole well, so heaps lie against each other along a crooked line; where
// nothing lies on it the top is a crumbly slope. A clear is a bucket that goes through the row (view/more/digger.gd has the bucket).
global uniform vec4 gust;     // x a thing has landed (1, going), yz where

float swept(float x) { return 0.03 + (x + 5.0) * 0.042; }            // when the bucket comes to it (digger.gd: the same)
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	vec3 mid = MODEL_MATRIX[3].xyz;
	midx = mid.x;
	lump = 0.5;
	vec3 v;
	if (dying < 0.5) {
		VERTEX = block_join(VERTEX, bn);
		op = VERTEX; on = bn;
		v = block_weld(VERTEX, op);
		vec3 w = op + bk_org;
		lump = vnoise(w.xy * 1.6 + 3.0) * 0.6 + vnoise(w.xy * 4.3) * 0.4;
		if (bk_who < 2) {
			vec3 q = bk_who == 1 ? w : mid + op;
			float loose = bk_who == 1 ? 1.0 : smoothstep(5.0, 4.7, abs(q.x)) * smoothstep(0.0, 0.3, q.y);
			vec2 f = vec2(vnoise(w.yx * 2.3 + 9.0) - 0.5, vnoise(w.xy * 2.1 + 31.0) - 0.5) * 0.19 + vec2(vnoise(w.yx * 6.1) - 0.5, vnoise(w.xy * 5.7 + 4.0) - 0.5) * 0.10;
			v.xy += f * loose;
			v.z += (lump - 0.45) * 0.24 * step(0.2, op.z);
			float near = gust.x * exp(-0.10 * dot(q.xy - gust.yz, q.xy - gust.yz));          // it settles when something falls on it
			v.y -= near * 0.05 * smoothstep(0.0, 1.0, q.y);
			v.x += near * 0.03 * sin(clock * 60.0 + w.y * 4.0);
			if (!bk_has(bk.x, 1) && bn.y > 0.3) v.y -= 0.10 * smoothstep(0.25, 0.5, abs(op.x)) * (bk_has(bk.x, op.x > 0.0 ? 8 : 4) ? 0.0 : 1.0);
		}
	} else {
		float r1 = bk_h(CUSTOM0.w + inst.a * 7.0 + 0.13), r2 = bk_h(CUSTOM0.w * 1.7 + inst.a * 3.0 + 0.71), r3 = bk_h(CUSTOM0.w * 2.3 + inst.a * 5.0 + 0.37);
		vec3 c = CUSTOM0.xyz, d = normalize(VERTEX - c + 0.0001);
		float k = bk2.y, go = swept(mid.x + c.x), t = max(k - go, 0.0);
		float r = mix(0.255, 0.10 + 0.13 * r2, smoothstep(0.0, 0.10, t)) * (1.0 + 0.35 * (vnoise(d.xy * 2.0 + r1 * 40.0) - 0.5)) * (1.0 - smoothstep(0.80, 1.0, k));
		float ro = t * 14.0 * (r1 - 0.5);
		vec3 dd = vec3(d.x * cos(ro) - d.y * sin(ro), d.x * sin(ro) + d.y * cos(ro), d.z);
		// pushed along in front of the bucket, thrown up over its lip, and down
		v = c + dd * r + vec3(t * (3.0 + 6.0 * r2) , t * (5.0 + 13.0 * r3) - 24.0 * t * t, t * (1.5 + 3.0 * r1));
		op = c + d * 0.3; on = d; bn = dd;
	}
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	bk_light.a = 0.0;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}
// stones that lie against each other: x how far to the next one, y which, zw where on it
vec4 stones(vec2 q, float ro) {
	vec2 i0 = floor(q - 0.5);
	float a = 9.0, b = 9.0, id = 0.0; vec2 at = vec2(0.0);
	for (int k = 0; k < 9; k++) {
		vec2 o = floor(q) + vec2(float(k % 3) - 1.0, float(k / 3) - 1.0);
		float h = ihash(o);
		vec2 e = q - o - 0.5 - 0.36 * vec2(sin(h * 40.0), cos(h * 71.0));
		float d = mix(max(abs(e.x * 0.8 + e.y * 0.6), abs(e.y * 0.8 - e.x * 0.6)), length(e), ro) * (0.8 + 0.4 * fract(h * 7.0));
		if (d < a) { b = a; a = d; id = h; at = e; } else b = min(b, d);
	}
	return vec4(b - a, id, at);
}
void fragment() {
	vec3 col = inst.rgb;
	vec3 q3 = op + bk_org;
	vec2 tq = face_uv(q3, on) + (dying > 0.5 ? vec2(inst.a * 40.0, midx) : vec2(0.0));
	float px = fwidth(tq.x) + fwidth(tq.y);
	float n1 = vnoise(tq * 3.1), n2 = vnoise(tq * 9.0), g1 = ihash(floor(tq * 34.0)), fine = 1.0 - smoothstep(0.03, 0.07, px);
	vec3 n = vec3((lump - 0.5) * 0.3, 0.0, 1.0);
	vec3 c = col;
	vec3 dirt = col * vec3(0.30, 0.24, 0.20);
	if (bk_kind == 0) {                                  // clay: wet, smeared, the shovel's strokes still in it
		float s = tq.y * 3.2 + 0.7 * sin(tq.x * 1.3 + 2.0) + 0.5 * n1;
		float f = fract(s);
		c = col * (0.70 + 0.35 * f) + vec3(0.10, 0.06, 0.05) * smoothstep(0.80, 0.98, f);
		c *= 1.0 - 0.45 * smoothstep(0.10, 0.0, f);
		n.xy += vec2(0.1, (f - 0.6) * 1.4);
		c += vec3(0.30, 0.22, 0.20) * smoothstep(0.62, 0.75, vnoise(vec2(tq.x * 2.0, s * 1.7))) * 0.25;       // wet
	} else if (bk_kind == 1 || bk_kind == 3 || bk_kind == 6) {          // broken stone; pebbles; clods
		float sz = bk_kind == 1 ? 3.3 : (bk_kind == 3 ? 3.0 : 2.3), ro = bk_kind == 1 ? 0.0 : (bk_kind == 3 ? 1.0 : 0.75);
		vec4 s = stones(tq * sz + 0.25 * (n1 - 0.5) * (1.0 - ro), ro);
		float h = s.y;
		vec2 lean = bk_kind == 3 ? s.zw * 2.2 : (bk_kind == 1 ? (vec2(fract(h * 17.0), fract(h * 31.0)) - 0.5) * 1.9 + s.zw * 0.5 : s.zw * 1.4 + (vec2(n2, vnoise(tq * 9.0 + 5.0)) - 0.5) * 1.3);
		n.xy += lean;
		c = mix(col, mix(col, vec3(0.55, 0.53, 0.50), 0.45), step(0.70, h)) * (0.66 + 0.58 * fract(h * 5.0));
		if (bk_kind == 3) c = mix(c, vec3(0.80, 0.80, 0.72), step(0.86, h) * 0.55) * (0.9 + 0.2 * sin(s.z * 14.0 + h * 9.0));
		float gap = smoothstep(0.02, 0.15 + px * sz * 0.5, s.x);
		c = mix(dirt * 0.45, c, gap);
	} else if (bk_kind == 2) {                           // sand: ripples, grains, a darker damp layer
		float s = sin(tq.y * 17.0 + 2.6 * vnoise(tq * vec2(1.4, 2.0)) * 3.0 + tq.x * 1.5);
		c = mix(col * 0.80, mix(col, vec3(1.0, 0.86, 0.60), 0.35), 0.5 + 0.5 * s);
		n.y += 0.45 * s;
		c *= 0.86 + 0.28 * mix(0.5, g1, fine);
		c = mix(c, vec3(0.45, 0.36, 0.26), smoothstep(0.10, 0.05, length(fract(tq * 1.3 + 0.2) - 0.5 - 0.3 * vec2(sin(ihash(floor(tq * 1.3 + 0.2)) * 50.0), cos(ihash(floor(tq * 1.3 + 0.2)) * 50.0)))) * 0.8);
	} else if (bk_kind == 4) {                           // slate: thin plates that lie slanting
		vec2 r = vec2(tq.x * 0.94 + tq.y * 0.34, tq.y * 0.94 - tq.x * 0.34);
		float y = r.y * 5.6 + (n1 - 0.5) * 1.2;
		float i = floor(y), f = y - i;
		float x = r.x * 1.5 + ihash(vec2(i, 5.0)) * 9.0;
		float h = ihash(vec2(i, floor(x)));
		c = mix(col, vec3(0.32, 0.30, 0.38), 0.30) * (0.55 + 0.75 * h);
		c *= 1.0 - 0.65 * smoothstep(0.24, 0.0, f) - 0.4 * smoothstep(0.05 + px, 0.0, min(fract(x), 1.0 - fract(x)));
		c += vec3(0.16, 0.14, 0.20) * smoothstep(0.80, 0.98, f);
		n.xy += vec2((h - 0.5) * 0.8, (f - 0.5) * 0.9);
	} else {                                             // topsoil: black crumbs, roots, stones; grass where it is open to the sky
		vec4 s = stones(tq * 5.0, 1.0);
		c = mix(col * vec3(0.50, 0.36, 0.26), col * vec3(0.95, 0.75, 0.52), s.y * 0.8 * smoothstep(0.0, 0.2, s.x));
		n.xy += s.zw * 1.2;
		float ro = abs(tq.y + 0.25 * sin(tq.x * 2.7 + 1.0) + 0.10 * sin(tq.x * 7.0) - 0.7 * floor((tq.y + 0.35) / 0.7));
		float root = smoothstep(0.045 + px * 0.5, 0.020, ro) * smoothstep(0.35, 0.5, n1 + 0.1);
		c = mix(c, vec3(0.66, 0.52, 0.34) * (0.7 + 0.4 * n2), root);
		c = mix(c, col * 1.15, smoothstep(0.62, 0.80, n1) * 0.55);
	}
	vec3 bq = block_in(op);
	if (!bk_has(bk.x, 1) && dying < 0.5 && bk_kind == 5 && bk_who < 3) {      // grass
		float bl = 0.10 + 0.20 * vnoise(vec2(tq.x * 13.0, 3.0)) * (0.7 + 0.6 * ihash(vec2(floor(tq.x * 26.0), 1.0)));
		float gr = on.y > 0.5 ? 1.0 : smoothstep(0.5 - bl - 0.03, 0.5 - bl + 0.03, op.y);
		c = mix(c, mix(vec3(0.10, 0.30, 0.03), vec3(0.36, 0.62, 0.10), ihash(vec2(floor(tq.x * 26.0), 2.0)) * 0.6 + 0.4 * smoothstep(0.3, 0.5, op.y)), gr);
	}
	// what kind of thing it is, by the light: from the upper left, warm; its skin turns away
	n.xy += sign(op.xy) * smoothstep(vec2(0.26), vec2(0.5), abs(bq.xy)) * 0.85;
	n = dying > 0.5 ? normalize(on + vec3(n.xy * 0.35, 0.0)) : normalize(abs(on.z) > 0.6 ? n : on * 1.4 + vec3(n.xy, 0.0) * 0.4);
	float lam = dot(n, normalize(vec3(-0.45, 0.72, 0.55)));
	c *= 0.42 + 0.86 * smoothstep(-0.35, 0.95, lam);
	c += vec3(0.30, 0.22, 0.12) * smoothstep(0.80, 1.0, lam) * 0.14;
	float rim = max(abs(bq.x), abs(bq.y));
	c = mix(c, dirt * 0.55, smoothstep(0.42, 0.50, rim + (n2 - 0.5) * 0.10) * step(0.5, abs(on.z)) * 0.75 * (dying > 0.5 ? 0.0 : 1.0));      // a line of its own dark crumbs where another begins
	c *= 0.92 + 0.10 * mix(0.5, g1, fine) + 0.03 * heat * beat + 0.12 * piece;
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) {
		float f = fbm(tq * 2.6 + vec2(0.0, -clock * 3.0));
		c = mix(c, mix(vec3(1.0, 0.14, 0.02), vec3(1.0, 0.70, 0.18), f) * (0.4 + 1.2 * f) * (1.0 + 0.3 * sin(clock * 14.0)), ar * 0.8);
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = c, emi = vec3(0.0);
	block_end(alb, emi, op, on);
	ALBEDO = alb + emi;
}
