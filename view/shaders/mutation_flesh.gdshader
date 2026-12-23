shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_back;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// what grows out of the well: lumps of flesh and hoses, drawn as the blocks are, in three tones and ink.
// kind 0: a hose (UV.y along it, a swelling runs up it with the beat); 1: lumps (MultiMesh; custom: when it comes, its own number, how red, steel)
uniform int kind = 0;
uniform vec3 col_ : source_color = vec3(0.62, 0.20, 0.24);
uniform vec3 col2_ : source_color = vec3(0.30, 0.33, 0.40);
uniform float grown = 1.0;
uniform float along = 20.0;
uniform float reach = 0.0;            // a hose's thickness, when it comes and goes
uniform float blast = 99.0;
varying flat vec4 cu;
varying vec3 n_;
varying vec3 lp;
void vertex() {
	cu = INSTANCE_CUSTOM;
	n_ = NORMAL;
	lp = VERTEX;
	if (kind == 0) {
		float y = UV.y * along;
		float sw = exp(-pow(fract(y * 0.11 - (clock * 0.35 + heat_t * 0.25) + UV2.x) - 0.5, 2.0) * 60.0);
		VERTEX += NORMAL * (sw * (0.05 + 0.030 * heat) + 0.012 * sin(y * 9.0));
		VERTEX -= NORMAL * reach * smoothstep(grown - 0.10, grown + 0.02, UV.y);          // (it grows along its length)
		VERTEX.x += 0.035 * sin(y * 1.3 + clock * 0.9 + UV2.x * 9.0) * sign(VERTEX.x);
	} else {
		float k = smoothstep(cu.x, cu.x + 0.22, grown);
		float pop_ = blast < 2.5 ? smoothstep(0.0, 0.08, blast - cu.y * 0.35) * smoothstep(2.5, 1.3, blast) : 0.0;
		float s = k * (1.0 + 0.07 * sin(clock * 2.3 + cu.y * 20.0) + 0.06 * beat * heat * 0.5) * (1.0 - pop_);
		VERTEX *= s;
		VERTEX += NORMAL * 0.06 * s * (vnoise(VERTEX.xy * 3.0 + cu.y * 40.0 + clock * 0.3) - 0.5) * 3.0;
	}
}
void fragment() {
	vec3 col = lin(col_), col2 = lin(col2_);
	vec3 n = normalize(NORMAL), v = normalize(VIEW);
	vec3 base = kind == 0 ? mix(col, col2, step(0.5, UV2.y)) : mix(mix(col, col * vec3(0.75, 0.55, 0.9), cu.z), col2, step(0.80, cu.w));
	bool steel = kind == 0 ? UV2.y > 0.5 : cu.w > 0.80;
	float ink = smoothstep(0.36, 0.28, dot(n, v));
	if (kind == 0) {
		float rib = abs(fract(UV.y * along * (steel ? 4.2 : 0.9) + (steel ? 0.0 : 0.3 * sin(UV.x * 6.28))) - 0.5);
		ink = max(ink, smoothstep(steel ? 0.12 : 0.05, steel ? 0.06 : 0.02, rib) * 0.85);
	} else {
		n = normalize(n + 0.9 * (vec3(vnoise(lp.yz * 4.5 + cu.y * 50.0), vnoise(lp.zx * 4.5 + cu.y * 20.0), 0.5) - 0.5));
		float vein = abs(vnoise(lp.xy * 4.0 + cu.y * 30.0) - 0.5);
		base = mix(base, base * 0.55 + vec3(0.12, 0.0, 0.02), smoothstep(0.05, 0.02, vein) * (steel ? 0.0 : 1.0));
	}
	float lam = dot(n, normalize(vec3(-0.45, 0.65, 0.55)));
	vec3 c = mix(base * vec3(0.22, 0.12, 0.26), base, smoothstep(0.30, 0.33, lam));
	c = mix(c, mix(base, vec3(1.0, 0.85, 0.74), 0.50), smoothstep(0.90, 0.915, lam));
	c = mix(c, vec3(0.90, 0.09, 0.06) * (0.6 + 0.4 * beat), smoothstep(0.55, 0.58, dot(n, normalize(vec3(0.7, -0.5, 0.35)))) * 0.6);
	c *= 1.0 - 0.95 * ink;
	ALBEDO = shown(c);
}
