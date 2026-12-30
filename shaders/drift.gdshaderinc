// Particles without CPU work: every instance drifts through a box and wraps around at its borders.
// INSTANCE_CUSTOM: random start position (xyz) and phase (w). shape: 0 glow, 1 leaf, 2 mist, 3 ghost
uniform vec3 box = vec3(20.0, 6.0, 60.0);
uniform vec3 origin = vec3(-10.0, 0.0, -50.0);
uniform vec3 vel = vec3(0.0);
uniform vec3 sway = vec3(0.4);
uniform float scroll = 0.0;
uniform float size = 0.2;
uniform int shape = 0;
uniform vec3 col : source_color = vec3(1.0, 0.8, 0.4);
uniform vec3 col2 : source_color = vec3(1.0, 0.6, 0.2);
uniform float strength = 1.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying float ph;
varying float fade;

void vertex() {
	ph = INSTANCE_CUSTOM.w;
	float t = TIME * (0.7 + ph * 0.6);
	vec3 p = INSTANCE_CUSTOM.xyz * box + vel * t;
	p.z += scroll;
	vec3 f = mod(p, box) / box;
	fade = smoothstep(0.0, 0.12, f.y) * smoothstep(1.0, 0.8, f.y) * smoothstep(0.0, 0.1, f.z) * smoothstep(1.0, 0.95, f.z);
	p = f * box + origin + sway * vec3(sin(t * 0.9 + ph * 40.0), sin(t * 1.3 + ph * 70.0), cos(t * 0.7 + ph * 90.0));
	vec3 v = VERTEX * size * (0.6 + 0.8 * fract(ph * 13.0));
	if (shape == 1) {           // tumbling leaf
		float a = t * 2.4 + ph * 30.0;
		float b = t * 1.7 + ph * 50.0;
		v = vec3(v.x * cos(a) - v.y * sin(a), (v.x * sin(a) + v.y * cos(a)) * cos(b), (v.x * sin(a) + v.y * cos(a)) * sin(b));
	}
	MODELVIEW_MATRIX = mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), VIEW_MATRIX * vec4(p, 1.0));
	VERTEX = v;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec3 c = mix(col, col2, fract(ph * 7.0));
	float a;
	if (shape == 0) {
		float tw = 0.55 + 0.45 * sin(TIME * (1.5 + ph * 2.0) + ph * 60.0);
		a = pow(clamp(1.0 - r, 0.0, 1.0), 2.2) * tw;
		c = mix(c, vec3(1.0), smoothstep(0.35, 0.0, r) * 0.7);
	} else if (shape == 1) {
		a = step(abs(p.x), 0.5 * (1.0 - p.y * p.y));
		c *= 0.75 + 0.35 * step(0.0, p.x);
	} else if (shape == 2) {
		float n = texture(noise_tex, UV * vec2(0.45, 0.3) + vec2(ph * 3.0 + TIME * 0.012, ph * 5.0)).r;
		a = smoothstep(1.0, 0.1, r) * smoothstep(0.25, 0.85, n);
	} else {
		float wob = 0.12 * sin(p.x * 11.0 + TIME * 3.0 + ph * 20.0);
		float y = -p.y;
		float body = y > 0.25 ? 1.0 - smoothstep(0.5, 0.56, length(vec2(p.x, y - 0.25))) : (1.0 - smoothstep(0.5, 0.56, abs(p.x))) * smoothstep(-0.8 + wob, -0.2 + wob, y);
		float eyes = 1.0 - smoothstep(0.07, 0.1, length(vec2((abs(p.x) - 0.19), (y - 0.3) * 0.7)));
		a = body * 0.55 * (1.0 - eyes * 0.9);
		a *= 0.6 + 0.4 * sin(TIME * 0.9 + ph * 40.0);
	}
	ALBEDO = c;
	ALPHA = clamp(a * fade * strength, 0.0, 1.0);
}
