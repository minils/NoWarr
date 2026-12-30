shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never;
// Sky behind the track: gradient, stars, moon with halo, drifting clouds and two mountain ridges
uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform vec3 moon_col : source_color = vec3(0.9, 0.95, 1.0);
uniform vec2 moon = vec2(0.62, 0.5);
uniform float aurora = 0.0;
uniform float aspect = 3.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 p = vec2(UV.x, 1.0 - UV.y);
	vec3 c = mix(low, high, smoothstep(0.25, 0.85, p.y));
	vec2 g = p * vec2(aspect, 1.0) * 70.0;
	vec2 id = floor(g);
	float h = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
	float star = step(0.955, h) * smoothstep(0.22, 0.0, length(fract(g) - 0.5)) * (0.6 + 0.4 * sin(TIME * 2.0 + h * 900.0));
	c += star * smoothstep(0.35, 0.6, p.y) * 0.8;
	vec2 m = (p - moon) * vec2(aspect, 1.0);
	float d = length(m);
	float crater = texture(noise_tex, m * 1.6 + 0.3).g;
	c += moon_col * (0.3 * exp(-d * 6.0) + 0.14 * exp(-d * 2.2));
	c = mix(c, moon_col * (0.78 + 0.3 * crater), smoothstep(0.088, 0.084, d));
	if (aurora > 0.0) {
		// Three curtains of northern lights
		for (int i = 0; i < 3; i++) {
			float f = float(i);
			float y = 0.52 + 0.07 * f + 0.07 * sin(p.x * (9.0 + f * 4.0) + TIME * 0.12 + f * 2.0) + 0.03 * sin(p.x * 31.0 - TIME * 0.2);
			float rays = 0.5 + 0.8 * texture(noise_tex, vec2(p.x * 3.0 + f * 0.3 + TIME * 0.004, 0.3)).r;
			c += mix(vec3(0.15, 1.0, 0.6), vec3(0.6, 0.3, 1.0), smoothstep(0.0, 0.2, p.y - y)) * smoothstep(-0.015, 0.01, p.y - y) * exp(-max(p.y - y, 0.0) * 13.0) * rays * 0.4 * aurora;
		}
	}
	float cl = texture(noise_tex, vec2(p.x * 0.9 + TIME * 0.003, p.y * 1.7)).r;
	c = mix(c, mix(low, moon_col, 0.28 + 0.3 * exp(-d * 4.0)), smoothstep(0.52, 0.95, cl) * 0.6);
	float r1 = 0.31 + 0.16 * texture(noise_tex, vec2(p.x * 0.55, 0.13)).g;
	float r2 = 0.24 + 0.14 * texture(noise_tex, vec2(p.x * 0.8 + 0.4, 0.57)).g;
	c = mix(c, mix(low, high, 0.35) * 0.92, smoothstep(0.004, -0.004, p.y - r1));
	c = mix(c, mix(low, high, 0.15), smoothstep(0.004, -0.004, p.y - r2));
	ALBEDO = mix(low, c, smoothstep(0.18, 0.34, p.y));
}
