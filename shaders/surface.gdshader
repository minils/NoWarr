shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// KayKit models: colors from the atlas, surface structure from tiling detail textures in object space.
#include "torches.gdshaderinc"
uniform sampler2D albedo : source_color, filter_linear_mipmap;
uniform sampler2D stone_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D leaf_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float detail_scale = 0.35;
uniform float detail = 1.0;
uniform float sway = 0.0;      // wind strength for green parts
uniform float bob = 0.0;       // floating up and down
uniform float ground_ao = 0.0; // darker towards the ground
uniform float glow = 0.0;
uniform float snow = 0.0;      // covers everything that faces up

varying vec3 op;
varying vec3 on;

void vertex() {
	op = VERTEX;
	on = NORMAL;
	if (sway > 0.0) {
		vec3 c = textureLod(albedo, UV, 0.0).rgb;
		float green = smoothstep(0.02, 0.1, c.g - max(c.r, c.b) * 0.9);
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float k = sway * green * max(VERTEX.y, 0.0);
		VERTEX.x += k * sin(TIME * 1.3 + w.x * 0.4 + VERTEX.z * 0.5);
		VERTEX.z += k * 0.5 * sin(TIME * 1.7 + w.x * 0.6);
	}
	VERTEX.y += bob * sin(TIME * 0.8 + MODEL_MATRIX[3].x + VERTEX.x * 0.12);
}

void fragment() {
	vec3 base = texture(albedo, UV).rgb;
	float green = smoothstep(0.02, 0.1, base.g - max(base.r, base.b));
	vec3 n = normalize(on);
	vec3 an = abs(n);
	vec3 p = op * detail_scale;
	vec3 dx = dFdx(p), dy = dFdy(p);
	vec2 uv, gx, gy;
	vec3 T, B;
	if (an.y > an.x && an.y > an.z) { uv = p.xz; gx = dx.xz; gy = dy.xz; T = vec3(1.0, 0.0, 0.0); B = vec3(0.0, 0.0, 1.0); }
	else if (an.x > an.z) { uv = vec2(p.z, -p.y); gx = vec2(dx.z, -dx.y); gy = vec2(dy.z, -dy.y); T = vec3(0.0, 0.0, 1.0); B = vec3(0.0, -1.0, 0.0); }
	else { uv = vec2(p.x, -p.y); gx = vec2(dx.x, -dx.y); gy = vec2(dy.x, -dy.y); T = vec3(1.0, 0.0, 0.0); B = vec3(0.0, -1.0, 0.0); }
	vec3 d = green > 0.5 ? textureGrad(leaf_tex, uv, gx, gy).rgb : textureGrad(stone_tex, uv, gx, gy).rgb;
	vec3 c = base * tint * mix(1.0, d.b * 2.0, detail);
	c = mix(c, vec3(0.80, 0.88, 1.0) * (0.75 + d.b * 0.4), smoothstep(0.25, 0.7, n.y + (d.b - 0.5) * 0.5) * snow);
	c *= mix(1.0, smoothstep(-0.6, 1.6, op.y) * 0.55 + 0.45, ground_ao);
	n = normalize(n + (T * (d.r * 2.0 - 1.0) + B * (d.g * 2.0 - 1.0)) * detail * 0.9);
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * n, 0.0)).xyz);
	ROUGHNESS = 1.0;
	EMISSION = c * torches(op, TIME) + base * glow;
}
