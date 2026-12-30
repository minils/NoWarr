shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// Grass blades: vertex color, UV.y = height along the blade
#include "torches.gdshaderinc"
varying vec3 op;
void vertex() {
	op = VERTEX;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += UV.y * UV.y * 0.16 * sin(TIME * 2.1 + w.x * 1.3 + VERTEX.z * 0.9);
}
void fragment() {
	vec3 c = COLOR.rgb * mix(0.35, 1.15, UV.y);
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	EMISSION = c * torches(op, TIME);
}
