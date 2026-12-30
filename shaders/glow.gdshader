shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Soft additive glow for projectiles, sparks and firelight. streak: bright head with a fading tail
uniform bool streak = false;
uniform float flicker = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a;
	if (streak) {
		float tail = smoothstep(1.0, -0.8, p.y) * smoothstep(-1.0, -0.8, p.y);
		a = exp(-abs(p.x) * 5.0) * (1.0 - abs(p.x)) * tail;
	} else a = pow(clamp(1.0 - length(p), 0.0, 1.0), 1.8);
	a *= 1.0 - flicker * (0.5 + 0.5 * sin(TIME * 12.0 + sin(TIME * 7.0) * 2.0));
	ALBEDO = mix(COLOR.rgb, vec3(1.0), smoothstep(0.55, 1.0, a) * 0.45) * a * COLOR.a * 1.6;
}
