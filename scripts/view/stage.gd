class_name Stage
extends Node3D
## Umgebung eines Levels: wiederverwendete Streckenstücke, Licht, Nebel.

const CHUNK := 16.0
const COUNT := 7
const LOOK := [
	{"sky": Color("1a2340"), "fog": Color("27335a"), "sun": Color("a9c4ff"), "amb": Color("6f7fb8"), "ground": Color("2f3b3a"),
		"floor": ["d_floor_dirt_large", "d_floor_dirt_large_rocky"], "tint": Color("9fb39a")},
	{"sky": Color("3a2238"), "fog": Color("60364a"), "sun": Color("ffc08a"), "amb": Color("8f7f9c"), "ground": Color("3a2f35"),
		"floor": ["d_floor_tile_large", "d_floor_tile_large", "d_floor_tile_large_rocks"], "tint": Color("d8c3b4")},
	{"sky": Color("0b1a20"), "fog": Color("103038"), "sun": Color("7fe0d0"), "amb": Color("4f7f88"), "ground": Color("0b1417"),
		"floor": ["d_floor_tile_large", "d_floor_tile_big_grate", "d_floor_tile_large"], "tint": Color("8fb0b0")},
]

var theme := 0
var chunks: Array[Node3D] = []
var _base := 0.0
static var _flame_mat: ShaderMaterial

static func prop(id: String) -> Mesh:
	return load("res://assets/baked/%s.res" % id)

static func atlas(tex: String, tint := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/tex/%s.png" % tex)
	m.albedo_color = tint
	m.roughness = 1.0
	m.metallic_specular = 0.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	return m

static func flame(size: float, inner := Color(1.0, 0.9, 0.5), outer := Color(1.0, 0.35, 0.05)) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(1, 1)
	mesh.center_offset = Vector3(0, 0.5, 0)
	q.mesh = mesh
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flame.gdshader")
	m.set_shader_parameter("inner", inner)
	m.set_shader_parameter("outer", outer)
	q.material_override = m
	q.scale = Vector3(size * 0.8, size, 1)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return q

func setup(th: int, rng_seed: int) -> void:
	theme = th
	var look: Dictionary = LOOK[th]
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = look.sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = look.amb
	env.ambient_light_energy = 0.9
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = look.fog
	env.fog_depth_begin = 26.0
	env.fog_depth_end = 72.0
	env.fog_density = 1.0
	env.fog_sky_affect = 0.0
	env.background_color = look.fog
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = look.sun
	sun.light_energy = 1.1
	sun.rotation_degrees = Vector3(-52, -38, 0)
	add_child(sun)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var mat := atlas("dungeon", look.tint)
	var hexmat := atlas("hexagon", Color("7f9a8c"))
	for i in COUNT:
		var c := _make_chunk(rng, mat, hexmat, look)
		c.position.z = -i * CHUNK
		add_child(c)
		chunks.append(c)

func _make_chunk(rng: RandomNumberGenerator, mat: Material, hexmat: Material, look: Dictionary) -> Node3D:
	var node := Node3D.new()
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sh := SurfaceTool.new(); sh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hex_used := false
	for r in 4:
		for c in 3:
			var id: String = look.floor[rng.randi() % look.floor.size()] if c != 1 else look.floor[0]
			var y := -0.1 if theme == 0 else -0.05
			st.append_from(prop(id), 0, Transform3D(Basis(Vector3.UP, (rng.randi() % 4) * PI / 2), Vector3((c - 1) * 4.0, y, -r * 4.0 - 2.0)))
	var fence := prop("h_fence_stone_straight").get_aabb().get_center()   # Modell sitzt am Feldrand
	for side in [-1.0, 1.0]:
		match theme:
			0:
				# Friedhof: Steinzaun, Bäume, Grabsteine
				for k in 5:
					if rng.randf() < 0.85:
						sh.append_from(prop("h_fence_stone_straight"), 0, _t(side * 6.1 - fence.x * 2.8, 0, -k * 3.2 - 1.6 - fence.z * 2.8, 0.0, 2.8)); hex_used = true
				for k in 3:
					var id: String = ["h_trees_A_medium", "h_trees_B_medium", "h_tree_single_A", "h_trees_A_large"][rng.randi() % 4]
					sh.append_from(prop(id), 0, _t(side * rng.randf_range(9.5, 15.0), -0.2, -rng.randf_range(0, 16), rng.randf() * TAU, rng.randf_range(2.6, 4.0)))
				for k in 3:
					st.append_from(prop("d_column"), 0, _t(side * rng.randf_range(7.0, 8.6), 0, -k * 5.0 - rng.randf_range(1, 4), rng.randf_range(-0.3, 0.3), rng.randf_range(0.7, 1.0)))
				if rng.randf() < 0.35:
					st.append_from(prop("d_rubble_half"), 0, _t(side * 9.0, -0.3, -8, rng.randf() * TAU, 0.9))
			1:
				# Burgruine: niedrige, teils zerbrochene Mauern und Banner
				for k in 4:
					var id: String = ["d_wall", "d_wall_broken", "d_wall_cracked", "d_wall_arched", "d_wall_broken"][rng.randi() % 5]
					st.append_from(prop(id), 0, _t(side * 6.7, -1.7, -k * 4.0 - 2.0, side * PI / 2, 1.0))
					if rng.randf() < 0.45:
						st.append_from(prop("d_banner_patternA_green" if rng.randf() < 0.5 else "d_banner_shield_yellow"), 0, _t(side * 6.1, -0.9, -k * 4.0 - 2.0, -side * PI / 2, 0.85))
				if rng.randf() < 0.6:
					st.append_from(prop("d_rubble_large"), 0, _t(side * 10.5, -1.0, -8, rng.randf() * TAU, 1.0))
			2:
				# Gruft: Pfeiler und Kerzen über dem Abgrund
				for k in 2:
					st.append_from(prop("d_pillar_decorated"), 0, _t(side * 6.9, -0.4, -k * 8.0 - 2.0, side * PI / 2, 1.0))
					st.append_from(prop("d_barrier_column"), 0, _t(side * 6.0, -0.2, -k * 8.0 - 6.0, PI / 2, 0.8))
					st.append_from(prop("d_candle_triple"), 0, _t(side * 5.4, 0, -k * 8.0 - 3.6, rng.randf() * TAU, 1.0))
	node.add_child(_mi(st.commit(), mat))
	if hex_used: node.add_child(_mi(sh.commit(), hexmat))
	for side in [-1.0, 1.0]:
		var ground := MeshInstance3D.new()
		var pm := PlaneMesh.new(); pm.size = Vector2(26, CHUNK)
		ground.mesh = pm
		ground.position = Vector3(side * 18.9, -0.25 if theme == 0 else -3.0, -CHUNK / 2)
		var gm := StandardMaterial3D.new(); gm.albedo_color = look.ground; gm.roughness = 1.0; gm.metallic_specular = 0.0
		ground.material_override = gm
		node.add_child(ground)
		var y := 1.4 if theme == 0 else (2.0 if theme == 1 else 0.75)
		var f := flame(0.8 if theme < 2 else 0.5, Color(1, .9, .5) if theme < 2 else Color(.7, 1, .9), Color(1, .4, .05) if theme < 2 else Color(.05, .7, .6))
		f.position = Vector3(side * (5.9 if theme < 2 else 5.4), y, -CHUNK * (0.25 if side < 0 else 0.75) if theme < 2 else -3.6)
		if theme < 2:
			var torch := MeshInstance3D.new()
			torch.mesh = prop("d_torch_lit"); torch.material_override = mat
			torch.position = f.position + Vector3(0, -0.75, 0)
			node.add_child(torch)
		node.add_child(f)
	return node

static func _t(x: float, y: float, z: float, rot: float, s: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * s), Vector3(x, y, z))

static func _mi(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func scroll_to(travelled: float) -> void:
	for i in COUNT:
		var z := fposmod(travelled - i * CHUNK, COUNT * CHUNK)
		chunks[i].position.z = z - (COUNT - 2) * CHUNK
