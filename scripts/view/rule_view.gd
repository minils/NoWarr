class_name RuleView
extends Node3D
## Look of everything that belongs to the rule of a single level: harvest wagon, banners, avalanche, gates.
## Like the things on the track they show their state by their parts, never by numbers.

var _dungeon: ShaderMaterial
var _halloween: ShaderMaterial
var _wagon: Node3D
var _wheels: Array[Node3D] = []
var _cargo: Array[Node3D] = []
var _banners := {}                 ## id -> Node3D
var _decor := {}
var _snow: Node3D
var _balls: Array[Node3D] = []
var _bounce := 0.0
var _broken := 0.0

func _init(sim: BattleSim, dungeon: ShaderMaterial, halloween: ShaderMaterial) -> void:
	_dungeon = dungeon; _halloween = halloween
	if not sim.wagon.is_empty(): _make_wagon()
	if sim.chase != INF: _make_avalanche()

func update(s: BattleSim, a: float, off: float, dt: float) -> void:
	if _wagon: _show_wagon(s, a, dt)
	if _snow: _show_avalanche(s, dt)
	for b in s.banners:
		if not _banners.has(b.id): _banners[b.id] = _make_banner()
		var n: Node3D = _banners[b.id]
		n.position = Vector3(b.x, 0, b.z + off)
		var cloth: Node3D = n.get_child(1)
		# The cloth sinks with every tear and lies on the ground in the end
		var left: float = b.hp / float(BattleSim.BANNER)
		cloth.position.y = move_toward(cloth.position.y, 0.75 * left if b.hp > 0 else -0.2, dt * 2.0)
		n.rotation.z = lerpf(n.rotation.z, 0.0 if b.hp > 0 else 1.35, minf(1.0, dt * 4.0))
		n.get_child(2).visible = b.hp > 0
		cloth.rotation.z = sin(Time.get_ticks_msec() * 0.03) * 0.25 * b.flash
		cloth.scale = Vector3(1.0, 0.45 + 0.55 * left, 1.0) * 0.72
	for d in s.decor:
		if not _decor.has(d.id): _decor[d.id] = _make_decor(d.kind)
		_decor[d.id].position = Vector3(d.x, 0, d.z + off)
	for nodes: Dictionary in [_banners, _decor]:
		var list: Array = s.banners if nodes == _banners else s.decor
		for id in nodes.keys():
			if not list.any(func(x): return x.id == id):
				nodes[id].queue_free()
				nodes.erase(id)

func _model(parent: Node3D, id: String, at: Vector3, s := 1.0, rot := 0.0) -> MeshInstance3D:
	var m := Stage._mi(Stage.prop(id), _dungeon if id.begins_with("d_") else _halloween)
	m.transform = Stage._t(at.x, at.y, at.z, rot, s)
	if SaveGame.fancy: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(m)
	return m

func _solid(parent: Node3D, mesh: Mesh, col: Color, at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.8
	mat.emission_enabled = true
	mat.emission = col * 0.2
	m.material_override = mat
	m.position = at
	if SaveGame.fancy: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(m)
	return m

func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new(); b.size = Vector3(x, y, z)
	return b

# --- Wagon ---------------------------------------------------------------------

func _make_wagon() -> void:
	_wagon = Node3D.new(); add_child(_wagon)
	var wood := Color("a9713f")
	_solid(_wagon, _box(1.7, 0.14, 2.3), wood, Vector3(0, 0.62, 0))
	for x: float in [-0.86, 0.86]:
		for y: float in [0.82, 1.08]: _solid(_wagon, _box(0.09, 0.17, 2.4), wood.lightened(0.12 if y > 1.0 else 0.0), Vector3(x, y, 0))
	for z: float in [-1.16, 1.16]: _solid(_wagon, _box(1.7, 0.4, 0.09), wood.darkened(0.1), Vector3(0, 0.9, z))
	for x: float in [-0.35, 0.35]: _solid(_wagon, _box(0.09, 0.09, 1.5), wood.darkened(0.25), Vector3(x, 0.55, -1.85))
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.75, 0.75]:
			var w := Node3D.new(); w.position = Vector3(x, 0.45, z); _wagon.add_child(w); _wheels.append(w)
			var rim := TorusMesh.new(); rim.inner_radius = 0.34; rim.outer_radius = 0.47; rim.rings = 14; rim.ring_segments = 6
			_solid(w, rim, Color("6d4526"), Vector3.ZERO).rotation.z = PI / 2
			for k in 3:
				var spoke := _solid(w, _box(0.07, 0.8, 0.08), Color("c08a52"), Vector3.ZERO)
				spoke.rotation.x = k * PI / 3
	# The harvest, taken away from the top
	for e in [["b_pumpkin_orange", -0.4, 0.68, 0.75, 0.8], ["d_barrel_large", 0.42, 0.68, 0.7, 0.4], ["b_pumpkin_yellow", 0.42, 0.68, -0.7, 0.8], ["d_barrel_large", -0.42, 0.68, -0.7, 0.4],
			["b_pumpkin_orange", 0.0, 0.68, 0.02, 0.95], ["b_pumpkin_yellow", -0.1, 1.2, 0.7, 0.75], ["b_pumpkin_orange", 0.1, 1.25, -0.65, 0.8],
			["b_pumpkin_orange", -0.42, 1.25, 0.05, 0.62], ["b_pumpkin_yellow", 0.42, 1.25, 0.05, 0.66], ["b_pumpkin_orange", 0.0, 1.68, 0.0, 0.85]]:
		_cargo.append(_model(_wagon, e[0], Vector3(e[1], e[2], e[3]), e[4], e[1] * 5.0))
	var glow := Stage.light_patch(3.0, Color(1.0, 0.75, 0.3, 0.4)); glow.position.y = 0.1
	_wagon.add_child(glow)

func _show_wagon(s: BattleSim, a: float, dt: float) -> void:
	var w := s.wagon
	var speed := s.scroll / BattleSim.SCROLL
	_bounce += dt * 14.0 * speed
	_broken = move_toward(_broken, 1.0 if s.halt.get("stuck", false) else 0.0, dt * 3.0)
	_wagon.position = Vector3(lerpf(w.px, w.x, a), absf(sin(_bounce)) * 0.04, w.z)
	_wagon.rotation = Vector3(0, clampf((w.px - w.x) * 6.0, -0.35, 0.35), _broken * 0.16 + sin(Time.get_ticks_msec() * 0.05) * 0.08 * w.flash)
	for k in 4: _wheels[k].rotation.x -= dt * 9.0 * speed
	_wheels[3].position.x = 1.0 + _broken * 0.5
	_wheels[3].rotation.z = _broken * 1.2
	for k in _cargo.size(): _cargo[k].visible = k < ceili(w.cargo / float(BattleSim.CARGO) * _cargo.size())

# --- Banners and gates -------------------------------------------------------------

func _make_banner() -> Node3D:
	var n := Node3D.new(); add_child(n)
	var pole := CylinderMesh.new(); pole.top_radius = 0.07; pole.bottom_radius = 0.09; pole.height = 3.4; pole.radial_segments = 8
	_solid(n, pole, Color("8a5a30"), Vector3(0, 1.7, 0))
	_model(n, "d_banner_shield_yellow", Vector3(0, 0.75, -0.2), 0.72)
	var glow := Stage.light_patch(1.8, Color(1.0, 0.8, 0.3, 0.45)); glow.position.y = 0.1
	n.add_child(glow)
	return n

func _make_decor(_kind: String) -> Node3D:
	var n := Node3D.new(); add_child(n)
	for side: float in [-1.0, 1.0]:
		_model(n, "d_pillar_decorated", Vector3(side * 5.6, 0, 0), 1.55)
		_model(n, "d_wall_pillar", Vector3(side * 9.6, 0, 0), 1.25)
		_model(n, "d_banner_patternA_green", Vector3(side * 5.6, 0.6, 0.9), 1.1)
		var f := Stage.flame(1.3); f.position = Vector3(side * 5.6, 6.2, 0); n.add_child(f)
	return n

# --- Avalanche ------------------------------------------------------------------------

func _make_avalanche() -> void:
	_snow = Node3D.new(); add_child(_snow)
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	var ball := SphereMesh.new(); ball.radius = 1.0; ball.height = 2.0; ball.radial_segments = 14; ball.rings = 7
	for k in 26:
		var m := _solid(_snow, ball, Color("e4efff").lerp(Color("a9c6ee"), rng.randf()), Vector3(-7.5 + 15.0 * (k % 13) / 12.0, 0.3 + 0.7 * (k / 13), 0.4 + (k / 13) * 1.5 + rng.randf_range(-0.3, 0.3)))
		m.scale = Vector3.ONE * rng.randf_range(0.75, 1.25)
		_balls.append(m)
	# A few boulders in it
	for k in 5: _solid(_snow, _box(0.7, 0.6, 0.7), Color("6d7f9c"), Vector3(-5.0 + k * 2.5, 0.8, 0.0)).rotation = Vector3(k, k * 2.0, k * 0.7)

func front(s: BattleSim) -> float:
	return s.radius + 1.0 + maxf(0.0, s.chase) * 0.62

func _show_avalanche(s: BattleSim, dt: float) -> void:
	var z := front(s)
	# After the finish it runs out behind the squad
	if s.state == BattleSim.State.WON: z += s.end_time * 5.0
	_snow.position.z = lerpf(_snow.position.z, z, minf(1.0, dt * 5.0)) if _snow.position.z > 0.0 else z
	var t := Time.get_ticks_msec() * 0.006
	for k in _balls.size():
		_balls[k].position.y = 0.3 + 0.7 * (k / 13) + absf(sin(t + k * 1.7)) * 0.55
		_balls[k].rotation.x -= dt * 5.0
