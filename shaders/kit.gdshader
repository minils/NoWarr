shader_type spatial;
// Built from simple shapes: the colour sits in the vertices, so that many parts share one draw call
uniform float glow = 0.22;
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = c;
	ROUGHNESS = 0.75;
	EMISSION = c * glow;
}
