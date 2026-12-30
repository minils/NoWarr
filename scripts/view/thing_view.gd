class_name ThingView
extends Node3D
## One object on the track that can be shot open (see LevelBuilder). Its state is shown by its parts, never by numbers.

const BONE := Color("e9e2cf")
const ICE := Color("9fe6ff")
## What cages are made of at each place
const BARS := [BONE, Color("4b4a5e"), Color("7fb8b0"), Color("a56c3c"), ICE]

var kind := ""
var parts: Array[Node3D] = []      ## vanish or light up one after another
var body: Node3D
var wheels: Array[Node3D] = []
var patch: MeshInstance3D
var _good := -1
var _swing := 0.0
var _props: ShaderMaterial
var _plants: ShaderMaterial
var _grown := 1.0                  ## things that appear during a halt rise from the ground

func _init(t: Dictionary, theme: int, dungeon: ShaderMaterial, halloween: ShaderMaterial) -> void:
	kind = t.kind
	_props = dungeon; _plants = halloween
	body = Node3D.new(); add_child(body)
	if t.z > -45.0: _grown = 0.0
	match kind:
		"cage": _cage(theme)
		"convoy": _convoy(t, theme)
		"rune": _rune()
		"pumpkin": _pumpkin(t)
		"ice": _ice(t)
		"barricade": _barricade()
		"fence": _fence(theme)
		"bell": _bell()
		"portal": _portal()
		"crystal": _crystal()
		"altar": _altar(t)

## Solid single-color part
func _solid(mesh: Mesh, col: Color, at: Vector3, parent: Node3D = body) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.75
	mat.emission_enabled = true
	mat.emission = Color(col, 1.0) * 0.22
	if col.a < 1.0: mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	m.position = at
	if SaveGame.fancy and col.a == 1.0: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(m)
	return m

func _model(id: String, at: Vector3, s := 1.0, rot := 0.0) -> MeshInstance3D:
	var m := Stage._mi(Stage.prop(id), _props if id.begins_with("d_") else _plants)
	m.transform = Stage._t(at.x, at.y, at.z, rot, s)
	if SaveGame.fancy: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	body.add_child(m)
	return m

func _glow(size: float, col: Color) -> void:
	patch = Stage.light_patch(size, col)
	patch.position.y = 0.12
	add_child(patch)

func _tube(r: float, h: float, r2 := -1.0, seg := 7) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r if r2 < 0.0 else r2; c.bottom_radius = r; c.height = h; c.radial_segments = seg; c.rings = 0
	return c

func _cage(theme: int) -> void:
	var col: Color = BARS[theme]
	var ice := theme == LevelData.Place.FROST
	for k in 10:
		var a := k * TAU / 10.0 + 0.3
		var at := Vector3(cos(a) * 0.92, 0.85, sin(a) * 0.72)
		var bar := Node3D.new(); bar.position = at; body.add_child(bar)
		if ice:
			var pr := PrismMesh.new(); pr.size = Vector3(0.42, 1.9 + 0.35 * (k % 3), 0.34)
			_solid(pr, Color(col, 0.62), Vector3.ZERO, bar).rotation.y = -a
		else:
			_solid(_tube(0.075, 1.6), col, Vector3.ZERO, bar)
			var knob := SphereMesh.new(); knob.radius = 0.13; knob.height = 0.26; knob.radial_segments = 8; knob.rings = 4
			for y: float in [-0.75, 0.8]: _solid(knob, col, Vector3(0, y, 0), bar)
		parts.append(bar)
	if not ice:
		var ring := TorusMesh.new(); ring.inner_radius = 0.78; ring.outer_radius = 0.95; ring.rings = 14; ring.ring_segments = 6
		_solid(ring, col.darkened(0.15), Vector3(0, 1.7, 0)).scale = Vector3(1.0, 1.0, 0.8)
		if theme == LevelData.Place.GRAVEYARD or theme == LevelData.Place.CRYPT: _model("b_skull", Vector3(0, 1.75, 0.45), 0.6)
	_glow(2.0, Color(1.0, 0.72, 0.3, 0.4))

## Middle of a cell of a prison wagon: two side by side, up to three floors, the top one bursts first
static func cell(k: int, cells: int) -> Vector3:
	return Vector3(0.0 if k == cells - 1 and cells % 2 == 1 else (k % 2) * 1.2 - 0.6, 0.72 + (k / 2) * 1.18, 0.0)

func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new(); b.size = Vector3(x, y, z)
	return b

func _convoy(t: Dictionary, theme: int) -> void:
	var arms: bool = t.gift == "weapon"
	var wood := Color("7a4a86") if arms else Color("8a5a34")
	var bars: Color = Color("ffd36a") if arms else BARS[theme].lightened(0.15)
	_solid(_box(2.6, 0.16, 1.9), wood, Vector3(0, 0.62, 0))
	for x: float in [-1.38, 1.38]:
		for z: float in [-0.6, 0.6]:
			var hub := Node3D.new(); hub.position = Vector3(x, 0.46, z); body.add_child(hub); wheels.append(hub)
			var rim := TorusMesh.new(); rim.inner_radius = 0.34; rim.outer_radius = 0.48; rim.rings = 14; rim.ring_segments = 6
			_solid(rim, wood.darkened(0.35), Vector3.ZERO, hub).rotation.z = PI / 2
			for k in 3: _solid(_box(0.07, 0.82, 0.08), wood.lightened(0.2), Vector3.ZERO, hub).rotation.x = k * PI / 3
	for x: float in [-0.5, 0.5]: _solid(_box(0.09, 0.09, 1.7), wood.darkened(0.2), Vector3(x, 0.55, -1.7))
	for k in t.cells:
		var at := cell(k, t.cells)
		var c := Node3D.new(); c.position = at; body.add_child(c); parts.append(c)
		_solid(_box(1.18, 0.09, 1.3), wood.lightened(0.15), Vector3(0, 1.13, 0), c)
		for x: float in [-0.54, 0.0, 0.54]: _solid(_box(0.08, 1.1, 0.08), bars, Vector3(x, 0.56, 0.6), c)
		for x: float in [-0.54, 0.54]: _solid(_box(0.08, 1.1, 0.08), bars, Vector3(x, 0.56, -0.6), c)
		if arms:
			var m := _model("d_chest_gold", Vector3(0, 0.05, 0), 0.62)
			body.remove_child(m); c.add_child(m)
	_glow(3.4, Color(0.75, 0.4, 1.0, 0.6) if arms else Color(1.0, 0.72, 0.3, 0.5))

func _rune() -> void:
	_model("b_gravestone", Vector3(0, -0.1, 0), 1.75)
	for k in 6:
		var pr := PrismMesh.new(); pr.size = Vector3(0.34, 0.36, 0.1)
		var m := _solid(pr, Color("3a2c58"), Vector3((k % 2) * 0.62 - 0.31, 0.75 + (k / 2) * 0.58, 0.42))
		if k % 2 == 1: m.rotation.z = PI
		(m.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		parts.append(m)
	_glow(2.6, Color.WHITE)

func _pumpkin(t: Dictionary) -> void:
	var big: float = maxf(1.0, t.w / 0.8)
	var rolls: bool = t.get("vx", 0.0) != 0.0
	var hub := Node3D.new(); body.add_child(hub); parts.append(hub)
	var m := _model("b_pumpkin_orange_jackolantern", Vector3.ZERO, 1.35 * big)
	body.remove_child(m); hub.add_child(m)
	if rolls:
		# Turns around its middle
		hub.position.y = 0.6 * big; m.position.y = -0.6 * big
	else:
		var f := Stage.flame(0.8 * big); f.position = Vector3(0, 1.5 * big, 0); body.add_child(f)
	_glow(2.4 * big, Color(1.0, 0.45, 0.1, 0.55))

## Part of a wall of ice. Thick parts tower over thin ones, and shards break off until there is a gap.
func _ice(t: Dictionary) -> void:
	var tall: float = clampf(0.75 + t.thick * 0.17, 1.3, 3.0)
	var n := maxi(3, roundi(t.w * 2.0 / 0.55))
	for row in (2 if tall > 1.9 else 1):
		for k in n:
			var pr := PrismMesh.new()
			pr.size = Vector3(0.95, tall * (0.8 + 0.3 * float((k * 7 + row * 3) % 5) / 4.0), 0.7)
			var m := _solid(pr, Color(ICE.lerp(Color("4f9fe0"), 0.25 * (k % 3) + 0.2 * row), 0.7), Vector3(-t.w + (k + 0.5) * t.w * 2.0 / n, pr.size.y * 0.5, (0.45 if row == 0 else -0.45)))
			m.rotation = Vector3(0.1 * (k % 3 - 1), 0.5 * (k % 2) - 0.25, 0.13 * ((k * 3) % 3 - 1))
			parts.append(m)
	# Breaks from the outside in, so that the frozen warriors are the last thing to be freed
	parts.sort_custom(func(a, b): return absf(a.position.x) < absf(b.position.x))
	_glow(t.w * 1.3, Color(0.3, 0.75, 1.0, 0.45))

func _barricade() -> void:
	for k in 3: parts.append(_model("d_crates_stacked", Vector3((k - 1) * 1.05, 0, 0.1 * k), 0.52, k * 1.3))
	for k in 2: _model("b_fence_broken", Vector3((k - 0.5) * 1.7, 0, 0.55), 0.45, 0.2 * (k - 0.5))
	_glow(2.2, Color(1.0, 0.4, 0.2, 0.4))

func _fence(theme: int) -> void:
	for k in 3:
		var p := _model("d_wall_archedwindow_gated" if theme == LevelData.Place.RUIN else "b_fence", Vector3((k - 1) * 1.42, 0, 0), 0.36 if theme != LevelData.Place.RUIN else 0.355)
		if theme != LevelData.Place.RUIN: p.scale = Vector3(0.36, 0.62, 0.6)
		parts.append(p)
	for k in 4: _model("b_fence_pillar", Vector3((k - 1.5) * 1.42, 0, 0), 0.6)
	_glow(2.2, Color(1.0, 0.75, 0.35, 0.35))

func _bell() -> void:
	_model("b_arch", Vector3.ZERO, 0.62)
	var hang := Node3D.new(); hang.position = Vector3(0, 2.0, 0.0); body.add_child(hang)
	_solid(_tube(0.62, 0.75, 0.32, 14), Color("e8a83a"), Vector3(0, -0.55, 0), hang)
	_solid(_tube(0.7, 0.1, 0.66, 14), Color("c98420"), Vector3(0, -0.95, 0), hang)
	var top := SphereMesh.new(); top.radius = 0.32; top.height = 0.5; top.radial_segments = 12; top.rings = 6
	_solid(top, Color("e8a83a"), Vector3(0, -0.18, 0), hang)
	var clapper := SphereMesh.new(); clapper.radius = 0.15; clapper.height = 0.3; clapper.radial_segments = 8; clapper.rings = 4
	_solid(clapper, Color("7a4a18"), Vector3(0, -1.05, 0), hang)
	parts.append(hang)
	_glow(2.4, Color(1.0, 0.8, 0.3, 0.45))

func _portal() -> void:
	_model("b_arch", Vector3.ZERO, 0.75)
	var q := QuadMesh.new(); q.size = Vector2(2.4, 2.9)
	var m := Stage._mi(q, Stage.material(preload("res://shaders/portal.gdshader"), {"noise_tex": Stage.tex("noise.png")}))
	m.position = Vector3(0, 1.4, 0.05)
	body.add_child(m); parts.append(m)
	_glow(3.0, Color(0.6, 0.25, 1.0, 0.7))

func _crystal() -> void:
	for e in [[0.0, 0.0, 1.5, 0.0], [-0.5, 0.1, 0.95, 0.35], [0.52, 0.05, 1.05, -0.32], [0.18, 0.35, 0.7, -0.15], [-0.22, 0.38, 0.6, 0.2]]:
		var up := _solid(_tube(0.36 * e[2] * 0.75, e[2], 0.26 * e[2] * 0.75, 6), Color(0.45, 0.85, 1.0, 0.72), Vector3(e[0], e[2] * 0.5, e[1]))
		up.rotation.z = e[3]
		_solid(_tube(0.26 * e[2] * 0.75, 0.4 * e[2], 0.0, 6), Color(0.75, 0.95, 1.0, 0.85), Vector3(0, e[2] * 0.7, 0), up)
		(up.material_override as StandardMaterial3D).emission = Color(0.1, 0.45, 0.7)
	_glow(2.8, Color(0.3, 0.8, 1.0, 0.6))

func _altar(t: Dictionary) -> void:
	_solid(_tube(1.25, 0.22, 1.18, 8), Color("6d6a80"), Vector3(0, 0.1, 0))
	_solid(_tube(1.0, 0.24, 0.94, 8), Color("85829a"), Vector3(0, 0.3, 0))
	if t.gift == "weapon": _model("d_chest_gold", Vector3(0, 0.4, 0), 0.8)
	# Candles go out one after another while the seal breaks
	for k in 6:
		var a := k * TAU / 6.0
		var at := Vector3(cos(a) * 1.08, 0.2, sin(a) * 1.08)
		_solid(_tube(0.07, 0.4), Color("efe6cf"), at + Vector3(0, 0.15, 0))
		var f := Stage.flame(0.42, Color(0.8, 1.0, 0.95), Color(0.1, 0.8, 0.7))
		f.position = at + Vector3(0, 0.33, 0)
		body.add_child(f); parts.append(f)
	_glow(2.6, Color(1.0, 0.8, 0.35, 0.5) if t.gift == "weapon" else Color(0.45, 1.0, 0.5, 0.45))

func show_state(t: Dictionary, dt: float) -> void:
	var part_left := clampf(t.hp / t.max, 0.0, 1.0)
	_grown = minf(1.0, _grown + dt * 2.5)
	scale = Vector3.ONE * maxf(0.02, _grown)
	body.scale = Vector3.ONE * (1.0 + 0.06 * t.flash)
	match kind:
		"convoy":
			for k in parts.size(): parts[k].visible = k < t.left
			# Shakes harder the closer the next cell is to bursting
			var near := 1.0 - fposmod(part_left * t.cells - 0.001, 1.0)
			body.rotation.z = sin(Time.get_ticks_msec() * 0.05) * 0.05 * t.flash * near
			body.scale = Vector3.ONE * (1.0 + 0.04 * t.flash)
			for w in wheels: w.rotation.x -= dt * 9.0 * t.get("drive", 0.0)
		"cage", "altar":
			for k in parts.size(): parts[k].visible = k < ceili(part_left * parts.size())
		"rune":
			var n := BattleSim.lit(t)
			if n != _good:
				_good = n
				for k in 6: (parts[k].material_override as StandardMaterial3D).albedo_color = (Color("ffd36a") if n >= 3 else Color("ff5a48")) if k < n else Color("3a2c58")
				remove_child(patch); patch.queue_free()
				_glow(2.6, Color(1.0, 0.8, 0.3, 0.75) if n >= 3 else Color(1.0, 0.2, 0.15, 0.6))
		"ice", "barricade":
			for k in parts.size(): parts[k].visible = k < ceili(part_left * parts.size())
		"pumpkin":
			if t.get("vx", 0.0) != 0.0: parts[0].rotation.z -= t.vx * dt / 0.65
			if t.has("fuse"): part_left = 0.0
			body.scale = Vector3.ONE * (1.0 + (1.0 - part_left) * 0.25 + 0.1 * t.flash + 0.03 * sin(Time.get_ticks_msec() * 0.008))
		"fence":
			for k in parts.size(): parts[k].rotation.x = -(1.0 - part_left) * 0.6 + t.flash * 0.08 * (k - 1)
		"bell":
			patch.visible = t.get("rest", 0.0) <= 0.0      # silent until it has recovered
			_swing = maxf(_swing * (1.0 - dt), t.flash)
			parts[0].rotation.x = sin(Time.get_ticks_msec() * 0.012) * 0.45 * _swing
		"portal": (parts[0].material_override as ShaderMaterial).set_shader_parameter("power", 0.45 + 0.55 * part_left + t.flash * 0.5)
