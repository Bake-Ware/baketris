// which of the seven pieces a block is of, from its colour
uniform vec3 pals[7];
int kind_of(vec3 c) {
	float m = max(c.r, max(c.g, c.b)) + 0.0001;
	c /= m;
	int best = 0;
	float bd = 9.0;
	for (int i = 0; i < 7; i++) {
		vec3 p = pals[i];
		p /= max(p.r, max(p.g, p.b)) + 0.0001;
		float d = distance(p, c);
		if (d < bd) { bd = d; best = i; }
	}
	return best;
}
