shader_type particles;
uniform float grav = 30.0;
uniform float drag = 0.6;
uniform float floor_y = -50.0;
uniform float spin = 9.0;
uniform bool stretch = false;
uniform float life_var = 0.5;
// emitted one by one from the CPU (emit_particle): CUSTOM.x size, .y age, .z life scale, .w seed
void start() {}
mat3 rot(vec3 ax, float a) {
	float s = sin(a), c = cos(a), o = 1.0 - c;
	return mat3(vec3(o * ax.x * ax.x + c, o * ax.x * ax.y + ax.z * s, o * ax.z * ax.x - ax.y * s),
		vec3(o * ax.x * ax.y - ax.z * s, o * ax.y * ax.y + c, o * ax.y * ax.z + ax.x * s),
		vec3(o * ax.z * ax.x + ax.y * s, o * ax.y * ax.z - ax.x * s, o * ax.z * ax.z + c));
}
void process() {
	CUSTOM.y += DELTA / (LIFETIME * CUSTOM.z);
	if (CUSTOM.y >= 1.0) {
		ACTIVE = false;
	}
	VELOCITY.y -= grav * DELTA;
	VELOCITY *= max(0.0, 1.0 - drag * DELTA);
	vec3 p = TRANSFORM[3].xyz;
	if (p.y < floor_y && VELOCITY.y < 0.0) {
		VELOCITY.y *= -0.35;
		VELOCITY.xz *= 0.6;
		p.y = floor_y;
	}
	float s = CUSTOM.x * (1.0 - CUSTOM.y * CUSTOM.y);
	mat3 b;
	if (stretch) {
		vec3 y = normalize(VELOCITY + vec3(0.0001, 0.0, 0.0));
		vec3 x = normalize(cross(y, vec3(0.0, 0.0, 1.0)) + vec3(0.0, 0.00001, 0.0));
		b = mat3(x * s, y * (s + length(VELOCITY) * 0.028 * (1.0 - CUSTOM.y)), cross(x, y) * s);
	} else {
		float sd = CUSTOM.w;
		vec3 ax = normalize(vec3(sin(sd * 91.0), cos(sd * 57.0), sin(sd * 33.0 + 1.0)) + vec3(0.001));
		b = rot(ax, sd * 6.28 + TIME * spin * (0.4 + sd)) * s;
	}
	TRANSFORM[0].xyz = b[0];
	TRANSFORM[1].xyz = b[1];
	TRANSFORM[2].xyz = b[2];
	TRANSFORM[3].xyz = p;
}
