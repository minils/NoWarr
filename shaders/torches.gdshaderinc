// Cheap torch light: every track chunk (16 m) has one torch per side, so the light repeats along z.
uniform vec3 torch_col : source_color = vec3(1.0, 0.55, 0.2);
uniform float torch_power = 0.0;
uniform vec4 torch_pos = vec4(5.9, 1.6, -4.0, -12.0); // x, y, z on the left, z on the right

vec3 torches(vec3 p, float time) {
	if (torch_power <= 0.0) return vec3(0.0);
	vec3 a = vec3(p.x + torch_pos.x, p.y - torch_pos.y, mod(p.z - torch_pos.z + 8.0, 16.0) - 8.0);
	vec3 b = vec3(p.x - torch_pos.x, p.y - torch_pos.y, mod(p.z - torch_pos.w + 8.0, 16.0) - 8.0);
	float fa = 0.88 + 0.12 * sin(time * 11.0 + sin(time * 7.0) * 2.0);
	float fb = 0.88 + 0.12 * sin(time * 13.0 + sin(time * 5.0) * 2.0);
	return torch_col * torch_power * (fa / (1.0 + dot(a, a) * 0.45) + fb / (1.0 + dot(b, b) * 0.45));
}
