class_name Stage
extends Node3D
## Level environment: recycled track chunks, light and fog.

const CHUNK := 16.0
const COUNT := 7
const LOOK := [
	{"high": Color("141c3c"), "fog": Color("33457a"), "sun": Color("b9ceff"), "amb": Color("7384c4"), "moon": Color("e6eeff"),
		"path": "graveyard", "path_tint": Color("c3cbe0"), "side_tint": Color("6f9a80"), "tint": Color("c4cbdc"), "hex": Color("8fb4a4"),
		"wet": 0.5, "torch": Color("ff9040"), "torch_pos": Vector4(5.9, 1.9, -4.0, -12.0)},
	{"high": Color("3a2048"), "fog": Color("8a4a56"), "sun": Color("ffc794"), "amb": Color("a08bb4"), "moon": Color("ffd9a0"),
		"path": "ruin", "path_tint": Color("ffe9d6"), "side_tint": Color("b98a5c"), "tint": Color("f2dccb"), "hex": Color("d8c39a"),
		"wet": 0.15, "torch": Color("ff8a3a"), "torch_pos": Vector4(5.9, 2.4, -4.0, -12.0)},
	{"high": Color("06151c"), "fog": Color("14505a"), "sun": Color("8fe8da"), "amb": Color("5f98a4"), "moon": Color("8ffff0"),
		"path": "crypt", "path_tint": Color("b4e0e4"), "side_tint": Color("2a5a5c"), "tint": Color("a9cfd0"), "hex": Color("8fc0b8"),
		"wet": 0.8, "torch": Color("38e0c0"), "torch_pos": Vector4(5.4, 1.1, -3.6, -3.6)},
]
const GRASS := [[Color("4f8a62"), Color("6f9f5a")], [Color("c98a3e"), Color("9a8a44")], [Color("2f8f84"), Color("49b89a")]]
const FLAME_Y := [1.5, 2.0, 0.75]

var theme := 0
var chunks: Array[Node3D] = []
var _drifts: Array[ShaderMaterial] = []

static func prop(id: String) -> Mesh:
	return load("res://assets/baked/%s.res" % id)

static func tex(file: String) -> Texture2D:
	return load("res://assets/tex/" + file)

static func material(shader: Shader, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	for k in params: m.set_shader_parameter(k, params[k])
	return m

## Material for KayKit models: atlas colors plus surface structure
static func atlas(id: String, tint := Color.WHITE, params := {}) -> ShaderMaterial:
	var m := material(preload("res://shaders/surface.gdshader"), {"albedo": tex(id + ".png"), "tint": tint,
		"stone_tex": tex("detail_stone.png"), "leaf_tex": tex("detail_leaf.png")})
	for k in params: m.set_shader_parameter(k, params[k])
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

## Soft light patch on the ground
static func light_patch(size: float, col: Color) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		st.set_color(col); st.set_uv(p * 0.5 + Vector2.ONE * 0.5); st.add_vertex(Vector3(p.x, 0, p.y) * size)
	return _mi(st.commit(), material(preload("res://shaders/glow.gdshader"), {"flicker": 0.25}))

static func sunlight(col: Color, energy: float, rot: Vector3, reach: float) -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.light_color = col
	sun.light_energy = energy
	sun.rotation_degrees = rot
	if SaveGame.fancy:
		sun.shadow_enabled = true
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = reach
		sun.shadow_opacity = 0.75
	return sun

func setup(th: int, rng_seed: int) -> void:
	theme = th
	var look: Dictionary = LOOK[th]
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = look.fog
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = look.amb
	env.ambient_light_energy = 0.8
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = look.fog
	env.fog_depth_begin = 24.0
	env.fog_depth_end = 78.0
	env.fog_density = 1.0
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	add_child(sunlight(look.sun, 1.25, Vector3(-48, -38, 0), 46.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var torch := {"torch_col": look.torch, "torch_pos": look.torch_pos, "torch_power": 1.5}
	var solid := torch.merged({"ground_ao": 1.0})
	var plants := solid.merged({"sway": 0.035, "detail_scale": 0.3})
	var ground := torch.merged({"path_tex": tex("ground_%s.jpg" % look.path), "path_nrm": tex("ground_%s_n.jpg" % look.path),
		"side_tex": tex("ground_forest.jpg"), "noise_tex": tex("noise.png"), "path_tint": look.path_tint, "side_tint": look.side_tint, "wet": look.wet,
		"path_half": 5.3 if th == 0 else 40.0})
	var ground_shader := preload("res://shaders/ground.gdshader")
	var mats := {"d": atlas("dungeon", look.tint, solid), "h": atlas("hexagon", look.hex, plants), "b": atlas("halloween", look.tint, plants),
		"grass": material(preload("res://shaders/foliage.gdshader"), torch), "float": atlas("dungeon", look.tint, {"bob": 0.35}),
		"crystal": atlas("halloween", Color("40e8d0"), {"bob": 0.35, "glow": 0.6}),
		"ground": material(ground_shader, ground), "side": material(ground_shader, ground.merged({"path_half": -40.0}, true))}
	for i in COUNT:
		var c := _make_chunk(rng, mats)
		c.position.z = -i * CHUNK
		add_child(c)
		chunks.append(c)
	var sky := QuadMesh.new(); sky.size = Vector2(150, 50)
	var back := _mi(sky, material(preload("res://shaders/backdrop.gdshader"), {"low": look.fog, "high": look.high, "moon_col": look.moon,
		"noise_tex": tex("noise.png"), "moon": Vector2(0.462, 0.475)}))
	back.position = Vector3(0, 14, -92)
	add_child(back)
	_ambience()

## Flying and floating things, different for every place
func _ambience() -> void:
	var all := AABB(Vector3(-13, 0.2, -48), Vector3(26, 6, 56))
	var sides := [AABB(Vector3(-15, 0.2, -52), Vector3(8.5, 3.2, 56)), AABB(Vector3(6.5, 0.2, -52), Vector3(8.5, 3.2, 56))]
	match theme:
		0:
			_drift(70, all, {"col": Color("d8ff70"), "col2": Color("8dffb0"), "size": 0.17, "sway": Vector3(1.2, 0.5, 1.0), "vel": Vector3(0.2, 0.06, 0)})
			_drift(34, all, {"shape": 1, "col": Color("c98a3a"), "col2": Color("8f9a4a"), "size": 0.13, "vel": Vector3(-0.9, -0.7, 0.2)}, false)
			for side: AABB in sides:
				_drift(5, side, {"shape": 3, "col": Color("cfe4ff"), "col2": Color("b0ffe0"), "size": 0.95, "sway": Vector3(0.6, 0.5, 0.5), "vel": Vector3(0, 0.12, 0)}, false)
				_drift(9, side, {"shape": 2, "col": Color("8fa6d8"), "col2": Color("7f96c8"), "size": 3.6, "strength": 0.34, "vel": Vector3(0.15, 0, 0)}, false)
			Ambience.flyers(self, 16, AABB(Vector3(-22, 4.0, -46), Vector3(44, 5, 34)), {"col": Color("1a1630"), "speed": 6.0, "flap": 15.0, "size": 0.75})
		1:
			_drift(60, all, {"col": Color("ffb050"), "col2": Color("ff6a30"), "size": 0.13, "sway": Vector3(0.7, 0.3, 0.7), "vel": Vector3(0.4, 0.9, 0)})
			_drift(60, all, {"shape": 1, "col": Color("e8862a"), "col2": Color("d8b03a"), "size": 0.15, "vel": Vector3(-1.4, -0.8, 0.3)}, false)
			for side: AABB in sides:
				_drift(8, side, {"shape": 2, "col": Color("e0a088"), "col2": Color("c88a90"), "size": 3.8, "strength": 0.26, "vel": Vector3(0.2, 0, 0)}, false)
			Ambience.flyers(self, 9, AABB(Vector3(-15, 6.0, -48), Vector3(30, 3, 24)), {"col": Color("20121c"), "circle": true, "speed": 4.5, "flap": 6.0, "size": 1.1})
			Ambience.flyers(self, 6, AABB(Vector3(-24, 5.0, -40), Vector3(48, 4, 26)), {"col": Color("20121c"), "speed": 5.0, "flap": 7.0, "size": 0.9})
		2:
			_drift(90, AABB(Vector3(-14, -3, -50), Vector3(28, 10, 56)), {"col": Color("60ffe0"), "col2": Color("7fb0ff"), "size": 0.15, "sway": Vector3(0.8, 0.4, 0.8), "vel": Vector3(0.1, 0.55, 0)})
			for side: AABB in [AABB(Vector3(-16, -2.5, -52), Vector3(9, 6, 56)), AABB(Vector3(7, -2.5, -52), Vector3(9, 6, 56))]:
				_drift(6, side, {"shape": 3, "col": Color("8ffff0"), "col2": Color("a0c8ff"), "size": 0.95, "vel": Vector3(0, 0.45, 0)}, false)
				_drift(12, side, {"shape": 2, "col": Color("2f9a98"), "col2": Color("3a7fa0"), "size": 4.2, "strength": 0.4, "vel": Vector3(0.15, 0.05, 0)}, false)
			Ambience.flyers(self, 12, AABB(Vector3(-20, 3.0, -46), Vector3(40, 5, 32)), {"col": Color("06201f"), "speed": 6.5, "flap": 16.0, "size": 0.7})

func _drift(count: int, area: AABB, params: Dictionary, glow := true) -> void:
	_drifts.append(Ambience.drift(self, count, area, params, glow))

func _make_chunk(rng: RandomNumberGenerator, mats: Dictionary) -> Node3D:
	var node := Node3D.new()
	var tools := {}
	# Adds a model to the merged mesh of its material: d_ dungeon, h_ hexagon, b_ halloween
	var put := func(id: String, x: float, y: float, z: float, rot: float, size: float, mat := ""):
		var key: String = mat if mat != "" else id.left(1)
		if not tools.has(key):
			tools[key] = SurfaceTool.new(); tools[key].begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[key].append_from(prop(id), 0, _t(x, y, z, rot, size))
	var any := func(list: Array): return list[rng.randi() % list.size()]
	var torch: Vector4 = LOOK[theme].torch_pos
	var fence := prop("h_fence_stone_straight").get_aabb().get_center()   # model sits at the tile edge
	for s: float in [-1.0, 1.0]:
		var torch_z := torch.z if s < 0 else torch.w
		match theme:
			0:
				# Graveyard: low stone fence, rows of graves, bare trees and pines
				for k in 5:
					if rng.randf() < 0.8:
						put.call("h_fence_stone_straight", s * 6.1 - fence.x * 2.8, -0.05, -k * 3.2 - 1.6 - fence.z * 2.8, 0.0, 2.8)
				for k in 5:
					put.call(any.call(["b_gravestone", "b_gravemarker_A", "b_gravemarker_B", "b_grave_A", "b_grave_B", "b_grave_A_destroyed"]),
						s * rng.randf_range(7.3, 8.3), -0.05, -k * 3.2 - rng.randf_range(0.8, 2.4), rng.randf_range(-0.3, 0.3), rng.randf_range(0.65, 0.9))
				for k in 2:
					put.call(any.call(["b_tree_dead_large", "b_tree_dead_medium"]), s * rng.randf_range(9.2, 11.5), -0.1, -k * 8.0 - rng.randf_range(1, 7), rng.randf() * TAU, rng.randf_range(0.9, 1.25))
				for k in 4:
					put.call(any.call(["h_trees_A_medium", "h_trees_B_medium", "h_trees_A_large"]), s * rng.randf_range(12.0, 18.0), 0.0, -rng.randf_range(0, 16), rng.randf() * TAU, rng.randf_range(2.8, 4.2))
				put.call(any.call(["b_skull_candle", "b_ribcage", "b_bone_A", "b_shrine_candles", "b_coffin", "b_pumpkin_orange_jackolantern", "h_rock_single_C"]),
					s * rng.randf_range(9.0, 10.5), 0.0, -rng.randf_range(2, 14), rng.randf() * TAU, 0.8)
				if rng.randf() < 0.22: put.call("b_crypt", s * 14.0, -0.1, -8.0, -s * PI / 2, 0.75)
				put.call("d_torch_lit", s * torch.x, FLAME_Y[0] - 0.75, torch_z, 0.0, 1.0)
			1:
				# Castle ruin: broken walls with banners, autumn trees below
				for k in 4:
					put.call(any.call(["d_wall", "d_wall_broken", "d_wall_cracked", "d_wall_arched", "d_wall_broken"]), s * 6.7, -1.7, -k * 4.0 - 2.0, s * PI / 2, 1.0)
					if rng.randf() < 0.5:
						put.call(any.call(["d_banner_patternA_green", "d_banner_shield_yellow"]), s * 6.1, -0.9, -k * 4.0 - 2.0, -s * PI / 2, 0.85)
				for k in 4:
					put.call(any.call(["b_tree_pine_orange_large", "b_tree_pine_yellow_large", "b_tree_pine_orange_medium", "b_tree_pine_yellow_medium"]),
						s * rng.randf_range(10.0, 17.0), -3.1, -k * 4.0 - rng.randf_range(0, 4), rng.randf() * TAU, rng.randf_range(0.7, 1.05))
				if rng.randf() < 0.5: put.call("d_rubble_large", s * 10.0, -2.6, -8.0, rng.randf() * TAU, 0.9)
				if rng.randf() < 0.6: put.call(any.call(["d_barrel_large", "d_sword_shield_broken", "d_crates_stacked"]), s * 5.55, 0.0, -rng.randf_range(5.5, 10), rng.randf() * TAU, 0.42)
				put.call("d_torch_lit", s * torch.x, FLAME_Y[1] - 0.75, torch_z, 0.0, 1.0)
			2:
				# Crypt: pillars and candles above the abyss, floating rubble and crystals
				for k in 2:
					put.call("d_pillar_decorated", s * 6.9, -0.4, -k * 8.0 - 2.0, s * PI / 2, 1.0)
					put.call("d_barrier_column", s * 6.0, -0.2, -k * 8.0 - 6.0, PI / 2, 0.8)
				put.call("d_candle_triple", s * torch.x, 0.0, torch_z, rng.randf() * TAU, 1.0)
				put.call(any.call(["b_skull_candle", "b_ribcage", "b_coffin", "b_shrine_candles", "b_skull"]), s * 5.5, 0.0, -11.5, -s * PI / 2, 0.55)
				for k in 2:
					put.call(any.call(["d_rubble_half", "d_wall_broken", "d_pillar"]), s * rng.randf_range(10, 15), rng.randf_range(-2.5, 1.5), -k * 8.0 - rng.randf_range(1, 7), rng.randf() * TAU, rng.randf_range(0.45, 0.8), "float")
				if not tools.has("crystal"):
					tools.crystal = SurfaceTool.new(); tools.crystal.begin(Mesh.PRIMITIVE_TRIANGLES)
				var prism := PrismMesh.new(); prism.size = Vector3(0.5, 1.0, 0.5)
				for k in 3:
					var at := Vector3(s * rng.randf_range(8.5, 13), rng.randf_range(-1.5, 2.5), -k * 5.3 - rng.randf_range(0, 5))
					var h := rng.randf_range(0.7, 1.5)
					var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * h)
					tools.crystal.append_from(prism, 0, Transform3D(b, at))
					tools.crystal.append_from(prism, 0, Transform3D(b * Basis(Vector3.RIGHT, PI), at - Vector3.UP * h))
		var f := flame(0.85) if theme < 2 else flame(0.5, Color(.7, 1, .9), Color(.05, .7, .6))
		f.position = Vector3(s * torch.x, FLAME_Y[theme], torch_z)
		node.add_child(f)
	for key in tools:
		var mi := _mi(tools[key].commit(), mats[key])
		if SaveGame.fancy and key != "crystal": mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		node.add_child(mi)
	node.add_child(_mi(_grass(rng), mats.grass))
	if theme == 0: node.add_child(_mi(_ground(-32, 32, 0.0), mats.ground))
	else: node.add_child(_mi(_ground(-6.4, 6.4, 0.0), mats.ground))
	if theme == 1:
		node.add_child(_mi(_ground(-32, -6, -3.0), mats.side))
		node.add_child(_mi(_ground(6, 32, -3.0), mats.side))
	return node

## Strip of ground; far outside it rises into gentle hills. The height repeats along z so that chunks fit together.
func _ground(x0: float, x1: float, y: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := maxi(2, int((x1 - x0) / 2.0))
	var nz := 8
	for k in nz + 1:
		for i in nx + 1:
			var p := Vector3(lerpf(x0, x1, i / float(nx)), y, -k * CHUNK / nz)
			p.y += smoothstep(11.0, 26.0, absf(p.x)) * (2.6 + 1.2 * sin(p.z * TAU / CHUNK + p.x * 0.4))
			st.set_normal(Vector3.UP); st.add_vertex(p)
	for k in nz:
		for i in nx:
			var a := k * (nx + 1) + i
			for ix in [a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2]: st.add_index(ix)
	return st.commit()

func _grass(rng: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tufts: int = [130, 60, 34][theme] if SaveGame.fancy else 24
	for i in tufts:
		var x := rng.randf_range(4.7, 6.2) if theme > 0 or rng.randf() < 0.6 else rng.randf_range(6.3, 11.0)
		var at := Vector3(x if i % 2 == 0 else -x, 0.0, -rng.randf() * CHUNK)
		var col: Color = GRASS[theme][0].lerp(GRASS[theme][1], rng.randf())
		var h := rng.randf_range(0.28, 0.62) * (1.3 if x > 6.2 else 0.8)
		for b in 6:
			var a := rng.randf() * TAU
			var dir := Vector3(cos(a), 0, sin(a))
			var foot := at + dir * 0.13
			var side := Vector3(cos(a + 1.3), 0, sin(a + 1.3)) * 0.045
			var tip := foot + dir * 0.16 + Vector3.UP * h * rng.randf_range(0.7, 1.1)
			for v in [[foot - side, 0.0], [foot + side, 0.0], [tip, 1.0]]:
				st.set_color(col); st.set_normal(Vector3.UP); st.set_uv(Vector2(0, v[1])); st.add_vertex(v[0])
	return st.commit()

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
	for m in _drifts: m.set_shader_parameter("scroll", travelled)
