class_name Ambience
extends RefCounted
## Things that float and fly around. All motion happens in shaders, so they cost no CPU time.

static func _multi(parent: Node3D, mesh: Mesh, mat: Material, count: int, seed_n: int) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed_n
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.custom_aabb = AABB(Vector3(-80, -20, -140), Vector3(160, 80, 200))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)

## Glowing dots, leaves, mist or ghosts (see shaders/drift.gdshaderinc) inside the given box
static func drift(parent: Node3D, count: int, area: AABB, params: Dictionary, glow := true) -> ShaderMaterial:
	var p := params.duplicate()
	p.box = area.size; p.origin = area.position
	p.noise_tex = Stage.tex("noise.png")
	var m := Stage.material(preload("res://shaders/drift_glow.gdshader") if glow else preload("res://shaders/drift.gdshader"), p)
	var q := QuadMesh.new(); q.size = Vector2(2, 2)
	_multi(parent, q, m, count if SaveGame.fancy else ceili(count * 0.4), count + int(area.position.x * 10.0))
	return m

## Flapping bats or birds inside the given box
static func flyers(parent: Node3D, count: int, area: AABB, params: Dictionary) -> void:
	var p := params.duplicate()
	p.box = area.size; p.origin = area.position
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Corners with their share of the wing beat (0 body, 1 tip)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, wa: float, wb: float, wc: float):
		for e in [[a, wa], [b, wb], [c, wc]]:
			st.set_color(Color(e[1], 0, 0)); st.add_vertex(e[0])
	tri.call(Vector3(-0.09, 0, -0.1), Vector3(0.09, 0, -0.1), Vector3(0, 0.03, 0.42), 0.0, 0.0, 0.0)
	tri.call(Vector3(-0.09, 0, -0.1), Vector3(0.09, 0, -0.1), Vector3(0, 0, -0.38), 0.0, 0.0, 0.0)
	for s: float in [-1.0, 1.0]:
		tri.call(Vector3(0, 0, 0.2), Vector3(0, 0, -0.16), Vector3(s * 0.5, 0.1, 0.16), 0.0, 0.0, 0.45)
		tri.call(Vector3(0, 0, -0.16), Vector3(s * 0.5, 0.1, 0.16), Vector3(s * 0.42, 0.02, -0.22), 0.0, 0.45, 0.4)
		tri.call(Vector3(s * 0.5, 0.1, 0.16), Vector3(s * 0.42, 0.02, -0.22), Vector3(s, 0, -0.1), 0.45, 0.4, 1.0)
	_multi(parent, st.commit(), Stage.material(preload("res://shaders/flyer.gdshader"), p), count, count * 7)
