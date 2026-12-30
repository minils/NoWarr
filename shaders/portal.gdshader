shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Swirling gate from which skeletons step
uniform vec3 col : source_color = vec3(0.6, 0.2, 1.0);
uniform float power = 1.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853;
	// Whole turns only, so that the seam of the angle stays invisible
	float n = textureLod(noise_tex, vec2(a + r * 0.6 - TIME * 0.12, r * 0.7 - TIME * 0.35), 0.0).r;
	float ring = smoothstep(1.0, 0.8, r) * smoothstep(0.2, 0.95, r);
	ALBEDO = (col * (0.35 + n * 1.5) + vec3(0.5) * ring * n) * smoothstep(1.0, 0.75, r) * power;
}
