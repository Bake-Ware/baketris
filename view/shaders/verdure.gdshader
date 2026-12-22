shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// GARDEN's hedges, climbers and blossom: each instance a tuft of nine leaves, or a flower of nine petals
// (BlockMesh.tuft), facing out of what it grows on. Lit at its corners by a low sun behind the trees: the
// leaves let it through.
uniform float wind = 0.0;              // a storm: 0..1
uniform float sky_l = 1.0;
global uniform vec4 gust;
varying vec3 lit;
varying vec2 luv;
varying flat vec4 cus;                 // what it is, how deep in the hedge, a seed, how far off
varying flat float leaf;
void vertex() {
	cus = INSTANCE_CUSTOM;             // x: 0 leaves, 1 rose, 2 white, 3 blue, 4 wisteria, 5 cherry
	float k = UV2.x, sd = cus.z * 91.0 + k * 1.37;
	int kind = int(cus.x + 0.5);
	float h = fract(sin(sd) * 437.58), h2 = fract(sin(sd * 1.7 + 2.0) * 917.31);
	float az = k * 0.698 + cus.z * 6.28 + (h - 0.5) * 0.5, tilt, L, W, curl = 0.2, r0 = 0.0, z0 = 0.0;
	float open = 0.75 + 0.10 * heat;
	if (kind == 0) { tilt = 0.25 + 0.7 * h; L = 0.62 + 0.35 * h2; W = 0.16; curl = 0.30; }
	else if (kind == 1) { float t = (k + 1.0) / 9.0; az = k * 2.4 + cus.z * 6.0; tilt = mix(1.45, 0.25, t * open); L = 0.18 + 0.32 * t; W = 0.12 + 0.13 * t; curl = 0.3; r0 = 0.04; z0 = 0.15; }
	else if (kind == 4) { az = k * 2.1; tilt = -0.2; L = 0.24; W = 0.10; }
	else { tilt = 0.30 + 0.4 * (1.0 - open) + (k > 4.5 ? 0.45 : 0.0); az = k * 1.2566 + (k > 4.5 ? 0.6 : 0.0) + cus.z * 6.0; L = k > 4.5 ? 0.26 : 0.40; W = 0.17; curl = 0.15; z0 = 0.10; }
	vec3 w = MODEL_MATRIX[3].xyz;
	float near = gust.x * exp(-0.03 * dot(w.xy - gust.yz, w.xy - gust.yz));
	float sw = sin(clock * 1.3 + heat_t * 0.5 + w.x * 0.5 + w.y * 0.4) * 0.06 + (near * 0.18 + wind * 0.28) * sin(clock * 19.0 + h * 9.0);
	az += sw;
	tilt += sw + wind * 0.25;
	float u = UV.x, v = UV.y;
	float prof = sin(3.1416 * pow(u, kind == 0 ? 0.8 : 1.35) * (kind == 0 ? 1.0 : 0.86));
	vec3 r = vec3(cos(az), sin(az), 0.0), s = vec3(-r.y, r.x, 0.0);
	vec3 at = r * (r0 + L * u * cos(tilt)) + s * W * prof * v + vec3(0.0, 0.0, z0 + L * (u * sin(tilt) - curl * u * u) + 0.25 * W * v * v);
	vec3 n = normalize(vec3(0.0, 0.0, max(cos(tilt), 0.2)) - r * (sin(tilt) - 2.0 * curl * u) - s * 0.5 * v);
	if (kind == 4) at += vec3(0.0, 0.0, 0.1);
	VERTEX = at;
	luv = UV;
	leaf = h2;
	vec3 o = normalize(MODEL_MATRIX[2].xyz);                     // out of the hedge
	vec3 wn = normalize(mat3(MODEL_MATRIX) * n);
	wn = normalize(wn * sign(wn.z + 0.0001) + o * 1.2);
	const vec3 SUN = vec3(-0.46, 0.60, -0.36);                    // low, behind the trees on the left
	float back = max(dot(wn, SUN), 0.0), through = pow(max(dot(o, normalize(vec3(-0.6, 0.75, 0.05))), 0.0), 2.0);
	lit = mix(vec3(0.15, 0.21, 0.33), vec3(0.40, 0.46, 0.60), wn.y * 0.5 + 0.5) * sky_l;
	lit += vec3(1.55, 1.02, 0.52) * (back * 0.8 + through * 0.75);
	lit += vec3(0.30, 0.22, 0.16) * max(wn.z, 0.0);
	if (kind == 5) lit = mix(lit, vec3(0.95, 0.80, 0.72), 0.55);          // blossom holds the light
	lit *= 1.0 - 0.80 * cus.y;
	lit += vec3(1.0, 0.55, 0.25) * near * 0.12;
}
void fragment() {
	int kind = int(cus.x + 0.5);
	float v = abs(luv.y), u = luv.x;
	vec3 c;
	if (kind == 0) {
		c = mix(vec3(0.030, 0.120, 0.022), vec3(0.150, 0.330, 0.045), leaf * (0.4 + 0.6 * u));
		c = mix(c, vec3(0.32, 0.36, 0.05), step(0.90, leaf) * 0.7);
		c *= 0.86 + 0.28 * smoothstep(0.0, 0.25, v);
	} else {
		vec3 a = kind == 1 ? vec3(0.86, 0.10, 0.22) : kind == 2 ? vec3(0.95, 0.90, 0.78) : kind == 3 ? vec3(0.16, 0.24, 0.85) : kind == 4 ? vec3(0.42, 0.22, 0.78) : vec3(0.95, 0.42, 0.55);
		vec3 b = kind == 1 ? vec3(1.0, 0.46, 0.48) : kind == 2 ? vec3(1.0, 0.98, 0.92) : kind == 3 ? vec3(0.45, 0.55, 1.0) : kind == 4 ? vec3(0.78, 0.62, 1.0) : vec3(1.0, 0.52, 0.60);
		c = mix(a * 0.75, b, u * (0.55 + 0.45 * leaf));
		if (kind > 1 && kind != 4) c = mix(kind == 2 ? vec3(0.95, 0.62, 0.05) : a * 0.5, c, smoothstep(0.10, 0.30, u));
	}
	vec3 e = c * lit;
	float dew = step(0.80, leaf) * smoothstep(0.10, 0.05, length((luv - vec2(0.62, 0.3)) * vec2(1.0, 0.34)));      // dew
	e += vec3(1.0, 0.95, 0.85) * dew * (0.25 + 0.75 * pow(0.5 + 0.5 * sin(clock * 1.7 + leaf * 90.0 + cus.z * 40.0), 8.0)) * step(float(kind), 0.5);
	ALBEDO = mix(e, vec3(0.20, 0.070, 0.085), cus.w);               // evening air
	ALBEDO = shown(ALBEDO);
}
