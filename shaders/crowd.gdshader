shader_type spatial;
render_mode unshaded, cull_disabled;
// Spielt gebackene Animationen ab. INSTANCE_CUSTOM: Startzeile, Bildzahl (<0 = Standbild), Phase, Aufblitzen

uniform highp sampler2D pos_tex : filter_nearest, repeat_disable;
uniform sampler2D nrm_tex : filter_nearest, repeat_disable;
uniform sampler2D albedo : source_color, filter_linear_mipmap;
uniform vec3 light_col : source_color = vec3(1.0);
uniform vec3 shade_col : source_color = vec3(0.35, 0.33, 0.55);
uniform vec3 rim_col : source_color = vec3(0.6);
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 glow_col : source_color = vec3(0.75, 0.3, 1.0);
uniform vec3 flash_col : source_color = vec3(1.0, 0.95, 0.8);

varying vec3 lit;
varying vec2 fx;

void vertex() {
	highp float n = INSTANCE_CUSTOM.y;
	highp float f = n < 0.0 ? clamp(INSTANCE_CUSTOM.z, 0.0, -n - 1.0) : mod(TIME * 15.0 + INSTANCE_CUSTOM.z, n);
	int a = int(f);
	int b = n < 0.0 ? min(a + 1, int(-n) - 1) : (a + 1) % int(n);
	int base = int(INSTANCE_CUSTOM.x + 0.5);
	int col = int(UV2.x + 0.5);
	VERTEX = mix(texelFetch(pos_tex, ivec2(col, base + a), 0).xyz, texelFetch(pos_tex, ivec2(col, base + b), 0).xyz, fract(f));
	NORMAL = texelFetch(nrm_tex, ivec2(col, base + a), 0).xyz * 2.0 - 1.0;
	vec3 wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	float d = dot(wn, normalize(vec3(-0.45, 0.8, 0.45))) * 0.5 + 0.5;
	lit = mix(shade_col, light_col, smoothstep(0.25, 0.85, d));
	lit += rim_col * pow(clamp(dot(wn, normalize(vec3(0.5, 0.35, -0.8))), 0.0, 1.0), 2.0);
	fx = vec2(INSTANCE_CUSTOM.w, COLOR.r);
}

void fragment() {
	vec3 c = texture(albedo, UV).rgb * tint * lit;
	c = mix(c, glow_col * 1.6, step(0.5, fx.y));
	ALBEDO = mix(c, flash_col, clamp(fx.x, 0.0, 1.0) * 0.75);
}
