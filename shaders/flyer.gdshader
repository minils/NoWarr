shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Flapping bats, ravens and birds. COLOR.r = wing (0 body, 1 tip). INSTANCE_CUSTOM: random xyz, phase
uniform vec3 box = vec3(60.0, 5.0, 40.0);   // crossing flight inside this box ...
uniform vec3 origin = vec3(-30.0, 5.0, -50.0);
uniform bool circle = false;                // ... or circles around its center
uniform float speed = 6.0;
uniform float flap = 12.0;
uniform float size = 1.0;
uniform vec3 col : source_color = vec3(0.1, 0.08, 0.15);
varying float shade;

void vertex() {
	float ph = INSTANCE_CUSTOM.w;
	vec3 r = INSTANCE_CUSTOM.xyz;
	vec3 p; vec3 dir;
	if (circle) {
		float rad = mix(0.35, 1.0, r.x) * box.x * 0.5;
		float a = TIME * speed / rad + ph * 6.283;
		p = origin + box * 0.5 + vec3(cos(a) * rad, (r.y - 0.5) * box.y + sin(a * 2.0 + ph * 9.0) * 0.4, sin(a) * rad * box.z / box.x);
		dir = normalize(vec3(-sin(a), 0.0, cos(a) * box.z / box.x));
	} else {
		float s = r.z > 0.5 ? 1.0 : -1.0;
		float t = TIME * speed * (0.8 + 0.4 * ph);
		p = origin + vec3(mod(r.x * box.x + t * s, box.x), r.y * box.y + sin(t * 0.7 + ph * 30.0) * 0.7, fract(r.z * 2.0) * box.z + sin(t * 0.25 + ph * 20.0) * 2.0);
		dir = normalize(vec3(s, 0.0, 0.35 * cos(t * 0.25 + ph * 20.0)));
	}
	float beat = sin(TIME * flap * (0.85 + ph * 0.3) + ph * 40.0);
	vec3 v = VERTEX;
	v.y += COLOR.r * beat * 0.55;
	v.x *= 1.0 - COLOR.r * abs(beat) * 0.25;
	shade = 0.75 + 0.5 * COLOR.r * (0.5 + 0.5 * beat);
	vec3 side = vec3(-dir.z, 0.0, dir.x);
	VERTEX = p + (side * v.x + vec3(0.0, 1.0, 0.0) * v.y + dir * v.z) * size;
}
void fragment() { ALBEDO = col * shade; }
