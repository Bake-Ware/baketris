shader_type canvas_item;
render_mode unshaded;
#include "pass.gdshaderinc"
// a theme with no pass of its own (or with it off, in LIGHT): only what they all have
void fragment() {
	COLOR = vec4(world(textureLod(TEXTURE, UV, 0.0).rgb, UV), 1.0);
}
