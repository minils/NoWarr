shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Track and surroundings: paving in the middle that fades into forest ground with a ragged edge.
#include "torches.gdshaderinc"
uniform sampler2D path_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_nrm : filter_linear_mipmap, repeat_enable;
uniform sampler2D side_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 path_tint : source_color = vec3(1.0);
uniform vec3 side_tint : source_color = vec3(1.0);
uniform float path_half = 5.3;   // half width of the paving, large values pave everything
uniform float wet = 0.35;
uniform float creep = 0.0;       // how much of the surroundings covers the paving, e.g. snow

varying vec3 op;

void vertex() { op = VERTEX; }

void fragment() {
	vec2 uv = op.xz / 16.0;
	vec3 wisps = texture(noise_tex, uv).rgb;
	vec3 path = texture(path_tex, uv * 3.0).rgb;
	vec3 nrm = texture(path_nrm, uv * 3.0).rgb * 2.0 - 1.0;
	vec3 side = texture(side_tex, uv * 2.0).rgb * side_tint;
	float lum = dot(path, vec3(0.33));
	float edge = abs(op.x) - path_half + (wisps.g - 0.5) * 2.6 - (lum - 0.35) * 1.6;
	float s = smoothstep(-0.25, 0.25, edge);
	// Grass also creeps into a few spots on the paving
	s = max(s, smoothstep(0.74, 0.86, wisps.r + (0.35 - lum) * 0.5) * 0.8 * step(path_half, 20.0));
	s = max(s, smoothstep(0.62, 0.40, wisps.g + lum * 0.35) * creep);
	vec3 c = mix(path * path_tint, side, s) * (0.72 + wisps.r * 0.56);
	ALBEDO = c;
	vec3 n = normalize(vec3(nrm.x * (1.0 - s) * 1.2, 1.0, -nrm.y * (1.0 - s) * 1.2));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float puddle = smoothstep(0.55, 0.8, wisps.b) * (1.0 - s);
	ROUGHNESS = mix(0.95, 0.38, wet * (0.4 + puddle * 0.6));
	SPECULAR = 0.5 * wet;
	EMISSION = c * torches(op, TIME) * 1.4;
}
