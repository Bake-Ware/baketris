shader_type spatial;
uniform float emis = 0.35;
uniform float metal = 0.1;
uniform float rough = 0.5;
void fragment() {
	ALBEDO = COLOR.rgb;
	METALLIC = metal;
	ROUGHNESS = rough;
	EMISSION = COLOR.rgb * emis;
}
