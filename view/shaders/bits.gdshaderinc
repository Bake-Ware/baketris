// A bit thrown off, worked out from how it was thrown (view/bits.gd): the instance's transform is not
// one but the throw. Columns: 0 how fast, 1 when / how big / for how long, 2 a seed / the floor, 3 where from.
uniform float now = 0.0;
uniform float grav = 30.0;
uniform float drag = 0.6;
varying flat float age;            // 0..1

vec3 bit_at(mat4 m, out vec3 vel, out float ag) {
	vec3 v0 = m[0].xyz, p0 = m[3].xyz;
	float t = max(now - m[1].x, 0.0);
	ag = clamp(t / max(m[1].z, 0.001), 0.0, 1.0);
	float d = max(drag, 0.01), e = exp(-d * t);
	vec3 g = vec3(0.0, -grav / d, 0.0);
	vec3 p = p0 + (v0 - g) * (1.0 - e) / d + g * t;
	vel = (v0 - g) * e + g;
	float fl = m[2].y;
	if (p.y < fl) {                // the floor: a hop, and it lies there
		float h = fl - p.y;
		p.y = fl + 0.45 * h * exp(-h * 0.55);
		vel.y *= -0.3;
	}
	return p;
}
