shader_type spatial;
render_mode unshaded, cull_disabled;
// Plays baked animations. INSTANCE_CUSTOM: first row, frame count (<0 = still frame), phase, flash

uniform highp sampler2D pos_tex : filter_nearest, repeat_disable;
uniform sampler2D nrm_tex : filter_nearest, repeat_disable;
uniform sampler2D albedo : source_color, filter_linear_mipmap;
uniform vec3 light_col : source_color = vec3(1.0);
uniform vec3 shade_col : source_color = vec3(0.35, 0.33, 0.55);
uniform vec3 rim_col : source_color = vec3(0.6);
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 glow_col : source_color = vec3(0.75, 0.3, 1.0);
uniform vec3 flash_col : source_color = vec3(1.0, 0.95, 0.8);

uniform sampler2D stone_tex : filter_linear_mipmap, repeat_enable;

varying vec3 wn;
varying vec2 grain;
varying vec2 fx;

void vertex() {
	grain = (VERTEX.xy + VERTEX.zz * vec2(0.7, 0.4)) * 0.55;   // rest pose, so the grain sticks to the figure
	highp float n = INSTANCE_CUSTOM.y;
	highp float f = n < 0.0 ? clamp(INSTANCE_CUSTOM.z, 0.0, -n - 1.0) : mod(TIME * 15.0 + INSTANCE_CUSTOM.z, n);
	int a = int(f);
	int b = n < 0.0 ? min(a + 1, int(-n) - 1) : (a + 1) % int(n);
	int base = int(INSTANCE_CUSTOM.x + 0.5);
	int col = int(UV2.x + 0.5);
	VERTEX = mix(texelFetch(pos_tex, ivec2(col, base + a), 0).xyz, texelFetch(pos_tex, ivec2(col, base + b), 0).xyz, fract(f));
	NORMAL = texelFetch(nrm_tex, ivec2(col, base + a), 0).xyz * 2.0 - 1.0;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	fx = vec2(INSTANCE_CUSTOM.w, COLOR.r);
}

void fragment() {
	vec3 g = texture(stone_tex, grain).rgb;
	vec3 n = normalize(normalize(wn) + (g.rrg * 2.0 - 1.0) * vec3(0.35, 0.0, 0.35));
	float d = dot(n, normalize(vec3(-0.45, 0.8, 0.45))) * 0.5 + 0.5;
	vec3 lit = mix(shade_col, light_col, smoothstep(0.25, 0.85, d));
	lit += rim_col * pow(clamp(dot(n, normalize(vec3(0.5, 0.35, -0.8))), 0.0, 1.0), 2.0);
	vec3 c = texture(albedo, UV).rgb * tint * lit * mix(1.0, g.b * 2.0, 0.55);
	c = mix(c, glow_col * 1.6, step(0.5, fx.y));
	ALBEDO = mix(c, flash_col, clamp(fx.x, 0.0, 1.0) * 0.75);
}
