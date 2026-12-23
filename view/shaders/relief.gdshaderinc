// Relief for a block's front: how far a place is from the edge of the body it is part of, and which way out that is; a
// normal worked out from a height goes through the block's own axes (it may be turned). After block.gdshaderinc.
varying vec4 rax_;      // (w: on, the way the block's own side faces; a varying is a whole slot, and phones have few)
varying vec4 ray_;
varying vec4 raz_;
#define rx rax_.xyz
#define ry ray_.xyz
#define rz raz_.xyz
#define on vec3(rax_.w, ray_.w, raz_.w)
#define RELIEF_ON(v) rax_.w = (v).x; ray_.w = (v).y; raz_.w = (v).z
#define RELIEF_AXES mat3 rel_m = mat3(MODELVIEW_MATRIX); rx = normalize(rel_m[0]); ry = normalize(rel_m[1]); rz = normalize(rel_m[2])
#define RELIEF(n) normalize(rx * (n).x + ry * (n).y + rz * (n).z)

// xy which way the nearest edge is, z how far inside of it (0 at the edge, -0.5 along the middle). r: how round its outer corners are
vec3 body_at(vec2 p, float r) {
	bool wx = bk_has(bk.y, p.x > 0.0 ? 8 : 4), wy = bk_has(bk.y, p.y > 0.0 ? 1 : 2);
	vec2 a = abs(p), s = vec2(p.x < 0.0 ? -1.0 : 1.0, p.y < 0.0 ? -1.0 : 1.0);
	if (!wx && !wy) {
		vec2 q = a - 0.5 + r, m = max(q, 0.0);
		float l = length(m);
		if (l > 0.0001) return vec3(m / l * s, l - r);
		return q.x > q.y ? vec3(s.x, 0.0, q.x - r) : vec3(0.0, s.y, q.y - r);
	}
	if (wx && !wy) return vec3(0.0, s.y, a.y - 0.5);
	if (wy && !wx) return vec3(s.x, 0.0, a.x - 0.5);
	if (bk_has(bk2.x, (p.y > 0.0 ? 1 : 4) * (p.x > 0.0 ? 2 : 1))) return vec3(0.0, 0.0, -0.5);
	vec2 e = vec2(0.5) - a;
	float d = length(e);
	return vec3(-e / max(d, 0.001) * s * -1.0, max(-d, -0.5));
}
// where a place is in a square of four (the O), its middle 0; or in a single one
vec2 body_mid(vec2 p) {
	return p + vec2(bk_has(bk.y, 8) ? -0.5 : bk_has(bk.y, 4) ? 0.5 : 0.0, bk_has(bk.y, 1) ? -0.5 : bk_has(bk.y, 2) ? 0.5 : 0.0);
}
// the armed smash's fire, over anything
void block_fire(inout vec3 alb, inout vec3 emi, vec2 uv, float sd, float edge, float on_) {
	if (on_ <= 0.0) return;
	float f = fbm(uv * 3.0 + vec2(sd, -clock * 3.0));
	vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), f) * (1.2 + 1.6 * edge * edge) * (0.8 + 0.3 * sin(clock * 14.0));
	emi = mix(emi, fire * 0.42, on_ * (0.45 + 0.45 * f));
	alb = mix(alb, vec3(0.25, 0.06, 0.02), on_ * 0.8);
}
// in the browser light and own light are added up as they are on the screen, which comes out paler: a little less of both. Before block_end
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
void block_even(inout vec3 alb, inout vec3 emi) { alb *= 0.74; emi *= 0.90; }
#else
void block_even(inout vec3 alb, inout vec3 emi) {}
#endif
