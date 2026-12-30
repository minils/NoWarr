shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Warnfläche des Bosses: füllt sich, bis der Schlag trifft
uniform float fill = 0.0;
uniform bool lane = false;
uniform vec3 col : source_color = vec3(0.85, 0.2, 1.0);
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = lane ? abs(p.x) : length(p);
	float ring = smoothstep(0.86, 0.92, r) * (1.0 - smoothstep(0.97, 1.0, r));
	float body = (1.0 - step(1.0, r)) * (r < fill ? 0.5 : 0.16);
	ALBEDO = col * (1.0 + ring);
	ALPHA = clamp(ring + body, 0.0, 1.0) * (0.75 + 0.25 * sin(TIME * 18.0));
}
