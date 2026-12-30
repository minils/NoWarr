shader_type spatial;
render_mode unshaded;
// Sea around the world map with moving light patches and foam along the shore
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.07, 0.25, 0.47);
uniform vec3 shallow : source_color = vec3(0.16, 0.62, 0.68);
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float shore = abs(w.x) - (6.4 + sin(w.z * 0.35) * 1.2);
	float a = texture(noise_tex, w.xz * 0.09 + vec2(TIME * 0.012, TIME * 0.008)).g;
	float b = texture(noise_tex, w.xz * 0.13 - vec2(TIME * 0.010, TIME * 0.014)).g;
	vec3 c = mix(shallow, deep, smoothstep(-0.5, 5.0, shore + (a - 0.5) * 2.0));
	float caustic = 1.0 - abs(a - b) * 9.0;
	c += vec3(0.35, 0.5, 0.5) * smoothstep(0.55, 1.0, caustic) * 0.45;
	float wave = sin(shore * 3.2 - TIME * 1.1 + a * 5.0);
	c = mix(c, vec3(0.92, 0.98, 1.0), smoothstep(0.82, 0.98, wave) * smoothstep(2.6, 0.2, shore) * 0.75);
	ALBEDO = c;
}
