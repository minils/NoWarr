shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 inner : source_color = vec3(1.0, 0.9, 0.5);
uniform vec3 outer : source_color = vec3(1.0, 0.35, 0.05);
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz), 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float w = sin(p.y * 9.0 - TIME * 9.0) * 0.12 * p.y + sin(p.y * 17.0 - TIME * 14.0) * 0.06 * p.y;
	float e = 1.0 - abs(p.x + w) / (0.55 * (1.0 - p.y) * smoothstep(-0.15, 0.25, p.y) + 0.02);
	e = clamp(e, 0.0, 1.0);
	ALBEDO = mix(outer, inner, e) * e * 1.3;
}
