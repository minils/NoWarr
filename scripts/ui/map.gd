extends Node3D
## World map: a path of ten places that are unlocked one after another.

const R := 1.1547      ## outer radius of a tile
const ROWS := 34
var cam := Camera3D.new()
var cam_z := 0.0
var _fan: MeshInstance3D
var _clouds: Array[MeshInstance3D] = []
var spots: Array[Vector3] = []
var buttons: Array[Button] = []
var root: Control
var bar: HBoxContainer
var coin_label: Label
var _drag := 0.0
var _vel := 0.0
var _marker: Node3D

func _ready() -> void:
	get_tree().paused = false
	Audio.music("map")
	_world()
	var layer := CanvasLayer.new()
	add_child(layer)
	root = Ui.root(layer)
	for n in range(1, 11):
		var b := Button.new()
		b.custom_minimum_size = Vector2(104, 104)
		b.size = b.custom_minimum_size
		var open := n <= SaveGame.unlocked
		var done := n < SaveGame.unlocked
		b.text = str(n)
		b.add_theme_font_size_override("font_size", 46)
		var col := Ui.MOSS if done else (Ui.GOLD if open else Color("4a4462"))
		for s in ["normal", "hover", "pressed", "disabled"]:
			var sb := Ui.box(col, 52, col.darkened(0.45))
			sb.content_margin_left = 0; sb.content_margin_right = 0
			sb.set_border_width_all(5); sb.border_width_bottom = 9
			b.add_theme_stylebox_override(s, sb)
		b.add_theme_color_override("font_color", Ui.PAPER if done else Ui.NIGHT)
		b.disabled = not open
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.pressed.connect(_choose.bind(n))
		root.add_child(b)
		buttons.append(b)
		if SaveGame.stars[n - 1] > 0:
			var st := Ui.stars(SaveGame.stars[n - 1], 36.0)
			st.position = Vector2(104 * 0.5 - 36.0 * 1.65, 98)
			b.add_child(st)
	var top := ColorRect.new()
	top.color = Color(Ui.NIGHT, 0.88)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	var y := Ui.safe_top(self)
	top.offset_bottom = y + 92
	root.add_child(top)
	var title := Ui.label("NoWarr", 58, Ui.GOLD)
	title.position = Vector2(30, y)
	root.add_child(title)
	coin_label = Ui.label("", 36)
	coin_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	coin_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	coin_label.offset_right = -30; coin_label.offset_top = y + 14
	root.add_child(coin_label)
	bar = HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 20)
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -150; bar.offset_bottom = -50
	root.add_child(bar)
	bar.add_child(Ui.button("Armory", func(): UpgradePanel.open(root, _refresh)))
	bar.add_child(Ui.button("Settings", func(): SettingsPanel.open(root, _refresh)))
	_refresh()
	cam_z = spots[mini(SaveGame.unlocked, 10) - 1].z
	_process(0.0)

func _refresh() -> void:
	coin_label.text = Ui.t("%d coins") % SaveGame.coins

func _choose(n: int) -> void:
	if absf(_drag) > 14.0: return
	Audio.play("click")
	var lv: LevelData = load(SaveGame.level_path(n))
	var m := Ui.modal(root)
	var v: VBoxContainer = m[1]
	v.add_child(Ui.label(Ui.t("Level %d") % n, 32, Ui.DIM, true))
	v.add_child(Ui.label(lv.title, 50, Ui.GOLD, true))
	var row := Ui.stars(SaveGame.stars[n - 1], 60.0)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(row)
	if lv.boss_name != "": v.add_child(Ui.label(Ui.t("Waiting at the end:\n%s") % Ui.t(lv.boss_name), 30, Ui.PAPER, true))
	v.add_child(Ui.label(Ui.t(lv.hint), 28, Ui.MOSS.lightened(0.35), true))
	v.add_child(Ui.label(Ui.t("For all stars:\n%s") % Ui.t(lv.goal), 28, Ui.PAPER, true))
	v.add_child(Ui.label(Ui.t("Reward: %d coins") % lv.reward, 28, Ui.PAPER, true))
	v.add_child(Ui.button("Set out", func():
		SaveGame.current = n
		get_tree().change_scene_to_file("res://scenes/battle.tscn"), 42))
	v.add_child(Ui.button("Back", func(): m[0].queue_free(), 28))

func _world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1c4a78")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9aa6dc")
	env.ambient_light_energy = 0.75
	var we := WorldEnvironment.new(); we.environment = env
	add_child(we)
	add_child(Stage.sunlight(Color("ffeccc"), 0.95, Vector3(-46, -50, 0), 34.0))
	Ui.apply_quality(get_viewport())
	var rng := RandomNumberGenerator.new(); rng.seed = 4
	for i in 10:
		spots.append(Vector3(sin(i * 1.35 + 0.4) * 2.3, 0.0, -i * 5.2))
	var mill := spots[2] + Vector3(-1.9, 0.05, -0.4)
	# Every place of the journey has its own country: graveyard, harvest fields, ruins, frost pass, crypt
	var lands: Array[SurfaceTool] = []
	for i in 5:
		lands.append(SurfaceTool.new())
		lands[i].begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(-5, ROWS):
		for c in range(-5, 6):
			var x := c * 2.0 + (1.0 if posmod(r, 2) == 1 else 0.0)
			var z := -r * R * 1.5
			var zone := _zone(z)
			var st := lands[zone]
			var near := 99.0
			for i in 60:
				var f := i / 59.0 * 9.0
				near = minf(near, Vector2(x, z).distance_to(_path(f)))
			var edge := absf(x) > 6.4 + sin(z * 0.35) * 1.2 or r < -3
			if edge:
				if absf(x) < 8.6 and rng.randf() < 0.3:
					st.append_from(Stage.prop(["h_waterlily_A", "h_waterplant_A"][rng.randi() % 2]), 0, Stage._t(x, -0.3, z, rng.randf() * TAU, 1.8))
				continue
			var lift := 0.0 if near < 1.6 else rng.randf_range(0.0, 0.25)
			st.append_from(Stage.prop("h_hex_grass"), 0, Transform3D(Basis(), Vector3(x, lift, z)))
			if near < 1.5 or Vector2(x - mill.x, z - mill.z).length() < 1.3: continue
			var pool: Array = [["h_trees_A_medium", "h_trees_B_medium", "h_trees_A_large", "h_hills_A_trees", "h_building_home_A_green", "h_hills_B_trees", ""],
				["h_building_grain", "h_building_grain", "h_trees_A_medium", "h_building_home_A_green", "h_hills_A_trees", ""],
				["h_trees_B_medium", "h_building_destroyed", "h_hills_A_trees", "h_trees_A_cut", "h_rock_single_C", ""],
				["h_mountain_A", "h_mountain_B_grass_trees", "h_trees_A_large", "h_trees_B_medium", "h_hills_B_trees", ""],
				["h_mountain_A", "h_mountain_C", "h_mountain_C", "h_trees_A_cut", "h_rock_single_C", ""]][zone]
			var id: String = pool[rng.randi() % pool.size()]
			if id != "":
				st.append_from(Stage.prop(id), 0, Transform3D(Basis(Vector3.UP, (rng.randi() % 6) * PI / 3), Vector3(x, lift, z)))
	# Landmarks next to some places
	for e in [[0, "h_building_church_green", 1.9], [3, "h_building_tower_A_yellow", -2.0], [5, "h_building_tower_A_yellow", 1.9], [1, "h_tent", 1.5], [7, "h_building_destroyed", -2.0]]:
		var p: Vector3 = spots[e[0]]
		lands[_zone(p.z)].append_from(Stage.prop(e[1]), 0, Transform3D(Basis(Vector3.UP, 0.4), p + Vector3(e[2], 0.05, -0.3)))
	lands[1].append_from(Stage.prop("h_windmill"), 0, Stage._t(mill.x, mill.y, mill.z, 0.0, 1.3))
	lands[4].append_from(Stage.prop("h_building_castle_yellow"), 0, Transform3D(Basis().scaled(Vector3.ONE * 1.5), spots[9] + Vector3(0, 0, -3.6)))
	var tints := [Color(0.50, 0.74, 0.80), Color(0.82, 0.70, 0.52), Color(0.66, 0.56, 0.62), Color(0.62, 0.78, 0.95), Color(0.30, 0.56, 0.68)]
	for i in 5:
		var land := Stage._mi(lands[i].commit(), Stage.atlas("hexagon", tints[i], {"sway": 0.03, "detail_scale": 0.55, "detail": 0.85, "snow": 0.9 if i == 3 else 0.0}))
		if SaveGame.fancy: land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(land)
	_alive(mill)
	# Dotted path, golden up to the current place
	var dot := CylinderMesh.new()
	dot.top_radius = 0.13; dot.bottom_radius = 0.13; dot.height = 0.08; dot.radial_segments = 10; dot.rings = 0
	for lit in [true, false]:
		var pts := []
		for i in 90:
			var f := i / 10.0
			if (f <= SaveGame.unlocked - 1) == lit: pts.append(_path(f))
		if pts.is_empty(): continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = dot; mm.instance_count = pts.size()
		for i in pts.size(): mm.set_instance_transform(i, Transform3D(Basis(), Vector3(pts[i].x, 0.06, pts[i].y)))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm
		var mat := StandardMaterial3D.new(); mat.albedo_color = Ui.GOLD if lit else Color("6a6480")
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = mat
		add_child(mi)
	# Hero at the current place
	var hero := CrowdRenderer.new("archer", "archer", 1, 0.62)
	hero.begin(); hero.add(0, 0, 0, hero.anims["cheer"], 0.0); hero.finish()
	_marker = hero
	hero.position = spots[mini(SaveGame.unlocked, 10) - 1] + Vector3(1.15, 0.0, 0.25)
	add_child(hero)
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 38
	cam.rotation_degrees = Vector3(-56, 0, 0)
	add_child(cam)

## Sea, clouds, birds, petals and the windmill
func _alive(mill: Vector3) -> void:
	var pm := PlaneMesh.new(); pm.size = Vector2(60, 110)
	var sea := Stage._mi(pm, Stage.material(preload("res://shaders/water.gdshader"), {"noise_tex": Stage.tex("noise.png")}))
	sea.position = Vector3(0, -0.32, -28)
	add_child(sea)
	_fan = Stage._mi(Stage.prop("h_windmill_fan"), Stage.atlas("hexagon"))
	_fan.position = mill + Vector3(0, 0.957, 0.332) * 1.3
	_fan.scale = Vector3.ONE * 1.3
	add_child(_fan)
	var white := Stage.atlas("hexagon", Color("d4dcec"), {"glow": 0.08, "detail": 0.3, "bob": 0.12})
	var rng := RandomNumberGenerator.new(); rng.seed = 9
	for i in 9:
		var c := Stage._mi(Stage.prop("h_cloud_big" if i % 2 == 0 else "h_cloud_small"), white)
		c.position = Vector3(rng.randf_range(-11, 11), rng.randf_range(3.4, 4.6), -i * 6.2 + 1.0)
		c.scale = Vector3.ONE * rng.randf_range(0.45, 0.75)
		if SaveGame.fancy: c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(c); _clouds.append(c)
	var low := AABB(Vector3(-7, 0.3, -54), Vector3(14, 2.1, 60))
	Ambience.flyers(self, 18, AABB(Vector3(-12, 2.6, -54), Vector3(24, 1.6, 58)), {"col": Color("f6f8ff"), "speed": 1.6, "flap": 8.0, "size": 0.32})
	Ambience.flyers(self, 7, AABB(spots[9] + Vector3(-3, 3.2, -6), Vector3(6, 1.2, 5)), {"col": Color("2a2038"), "circle": true, "speed": 1.4, "flap": 6.0, "size": 0.3})
	Ambience.drift(self, 60, low, {"shape": 1, "col": Color("ffd0e4"), "col2": Color("fff2a8"), "size": 0.07, "vel": Vector3(0.5, -0.12, 0.1)}, false)
	Ambience.drift(self, 70, low, {"col": Color("fff0a0"), "col2": Color("ffffff"), "size": 0.09, "vel": Vector3(0.1, 0.1, 0)})

func _zone(z: float) -> int:
	return clampi(int((2.6 - z) / 10.4), 0, 4)

func _path(f: float) -> Vector2:
	return Vector2(sin(f * 1.35 + 0.4) * 2.3, -f * 5.2)

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed: _drag = 0.0

func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
		_drag = 0.0; _vel = 0.0
	elif ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag += ev.relative.y
		_vel = -ev.relative.y * 0.022
		cam_z += _vel

func _process(dt: float) -> void:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		cam_z += _vel
		_vel *= pow(0.02, dt)
	cam_z = clampf(cam_z, spots[9].z + 1.0, spots[0].z - 3.0)
	_fan.rotation.z += dt * 0.9
	for c in _clouds:
		c.position.x += dt * 0.35
		if c.position.x > 12.0: c.position.x = -12.0
	cam.position = Vector3(0, 14.5, cam_z + 10.2)
	for i in buttons.size():
		buttons[i].position = cam.unproject_position(spots[i] + Vector3(0, 0.3, 0)) - buttons[i].size / 2

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST: get_tree().quit()
