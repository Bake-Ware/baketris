shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(1280.0, 800.0);
	vec3 c;
	// a soft pencil over all of it, the page not flat
	float w = in_play(uv, 0.01);
	float st = floor(clock * 5.0);
	vec2 j = (vec2(pn(px / 22.0 + st * 3.0), pn(px / 22.0 + 40.0 + st * 3.0)) - 0.5) * 0.0022 * (1.0 - w) * (1.0 + 0.5 * heat);
	vec2 u = uv + j;
	c = textureLod(TEXTURE, u, 0.0).rgb;
	vec2 o = vec2(1.3) / vec2(1280.0, 800.0);
	float gx = lum(textureLod(TEXTURE, u + vec2(o.x, 0.0), 0.0).rgb) - lum(textureLod(TEXTURE, u - vec2(o.x, 0.0), 0.0).rgb);
	float gy = lum(textureLod(TEXTURE, u + vec2(0.0, o.y), 0.0).rgb) - lum(textureLod(TEXTURE, u - vec2(0.0, o.y), 0.0).rgb);
	float e = smoothstep(0.22, 0.6, length(vec2(gx, gy)));
	float tooth = 0.55 + 0.45 * ph(floor(px / 1.5));
	c = mix(c, vec3(0.10, 0.10, 0.16), e * tooth * 0.40 * (1.0 - 0.6 * w));
	float l = lum(c);
	float h = smoothstep(0.5, 0.2, abs(fract((px.x + px.y * 0.9) / 6.0 + 0.3 * pn(px / 40.0)) - 0.5));
	c = mix(c, c * 0.80, h * smoothstep(0.55, 0.25, l) * tooth * 0.6 * (1.0 - w));
	float fold = abs(uv.x - 0.5) ;
	c *= 0.975 + 0.035 * pn(uv * vec2(3.0, 2.0)) - 0.02 * (ph(px * 0.7) - 0.5);
	c *= 1.0 - 0.14 * smoothstep(0.35, 0.75, length((uv - 0.5) * vec2(1.3, 1.0))) * (1.0 - 0.5 * w) + 0.0 * fold;
	COLOR = vec4(world(c, UV), 1.0);
}
