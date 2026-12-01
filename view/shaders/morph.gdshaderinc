// One theme turning into another: a front that goes out from the piece. morph_r is how far it has
// got (world units; a thousand when nothing is turning), morph_c where from.
global uniform float morph_r;
global uniform vec4 morph_c;      // xy in the world, zw on the screen
uniform float role = 0.0;         // 1: of the theme that comes, -1: of the one that goes

// 0 before the front has come to a block, 1 when it has gone by
float morph_at(vec3 p) {
	return clamp((morph_r - distance(p.xy, morph_c.xy)) / 3.4, 0.0, 1.0);
}
// a block's shape on the way: to a ball and out of it again as the other theme's
vec3 morph_shape(vec3 v, vec3 at) {
	if (role == 0.0) return v;
	float k = morph_at(at);
	bool here = role < 0.0 ? k < 0.5 : k >= 0.5;
	float b = smoothstep(0.0, 1.0, 1.0 - abs(k * 2.0 - 1.0));
	vec3 ball = normalize(v + vec3(0.0001)) * (0.40 + 0.14 * b);
	return here ? mix(v, ball, b) : vec3(0.0);
}
float morph_glow(vec3 at) {
	if (role == 0.0) return 0.0;
	float k = morph_at(at);
	return pow(1.0 - abs(k * 2.0 - 1.0), 2.0);
}
