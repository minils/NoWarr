extends Node3D
## Shows a battle and forwards input to BattleSim.

var sim: BattleSim
var level: LevelData
var autoplay := false        ## driven by the bot (preview images)
var stage: Stage
var cam := Camera3D.new()
var heroes: Array[CrowdRenderer] = []
var foes: Array[CrowdRenderer] = []
var boss_view: CrowdRenderer
var fx: Fx                  ## solid bits: bones, wood
var sparks: Fx              ## glowing bits: magic, gold, fire
var bolts: MultiMeshInstance3D
var orbs: MultiMeshInstance3D
var coins: MultiMeshInstance3D
var blobs: MultiMeshInstance3D
var dying: Array = []
var camps := {}              ## id -> Node3D
var rules: RuleView                 ## wagon, banners, avalanche: what only some levels have
var frost: TextureRect              ## white rim at the bottom while the avalanche is close
var star_row: Control
var thing_nodes := {}
var masks: MultiMeshInstance3D          ## pumpkin heads on the harvest fields
var _mask_buf := PackedFloat32Array()
var wall_nodes := {}
var hazard_nodes := {}
var member_x := PackedFloat32Array()
var member_z := PackedFloat32Array()
var _acc := 0.0
var _shake := 0.0
var _lean := 0.0
var _done := false
var _warned := false         ## explained once per battle that enemies slipping past cost warriors
var tilt := Tilt.new()

var root: Control
var lbl_count: Array[Label] = []
var lbl_weapon: Label                ## name of the current weapon, in the colour of its shots
var _glint := 0.0
var lbl_coin: Label
var lbl_msg: Label
var lbl_fps: Label
var bar: ProgressBar
var boss_box: VBoxContainer
var boss_bar: ProgressBar
var _msg_t := 0.0
var _next_msg := ""
var _blob_buf := PackedFloat32Array()
var _bolt_buf := PackedFloat32Array()
var _orb_buf := PackedFloat32Array()
var _coin_buf := PackedFloat32Array()
var _dungeon: ShaderMaterial
var _halloween: ShaderMaterial

const BLOBS := 900
## Colour and size of the shots with every weapon
const BOLTS := [["b8ff6a", 1.0], ["f0ff5a", 1.0], ["ffd23a", 1.25], ["5affd0", 1.35], ["6ab8ff", 1.35], ["ff8a2a", 1.6], ["ff5a3a", 1.9], ["ff6ad0", 1.9], ["f4e6ff", 2.3]]
const COINS := 80
const MASKS := 200
## Skeletons look different at every place
const FOES := [
	{"tint": Color.WHITE, "rim_col": Color("8a3fd0"), "shade_col": Color("4c3a78")},
	{"tint": Color("ffdcc0"), "rim_col": Color("d0603f"), "shade_col": Color("5a3a58")},
	{"tint": Color("b4f0dc"), "rim_col": Color("20b0a0"), "shade_col": Color("23505e"), "glow_col": Color("30ffd0")},
	{"tint": Color("e6d2a0"), "rim_col": Color("d07a20"), "shade_col": Color("5a4030"), "glow_col": Color("ff9a30")},
	{"tint": Color("a8d8ff"), "rim_col": Color("60b8ff"), "shade_col": Color("34508a"), "glow_col": Color("60d8ff")},
]

func _ready() -> void:
	level = load(SaveGame.level_path(SaveGame.current))
	sim = BattleSim.new(level, SaveGame.up)
	Audio.music("battle")
	stage = Stage.new()
	add_child(stage)
	stage.setup(level.theme, level.level_seed)
	_dungeon = Stage.atlas("dungeon", Color.WHITE, {"glow": 0.12})
	_halloween = Stage.atlas("halloween", Color.WHITE, {"glow": 0.16})
	Ui.apply_quality(get_viewport())
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 40
	cam.far = 120
	add_child(cam)
	var warm := {"light_col": Color("fff0d0"), "rim_col": Color("c79a3a"), "shade_col": Color("5a5478")}
	for id in ["archer", "knight", "mage"]:
		var r := CrowdRenderer.new(id, id, 230, 0.5, warm)
		add_child(r); heroes.append(r)
	var cold: Dictionary = FOES[level.theme].merged({"light_col": Color("f4f0ff")})
	foes.append(CrowdRenderer.new("minion", "skeleton", BattleSim.MAX_ENEMIES, 0.5, cold))
	foes.append(CrowdRenderer.new("brute", "skeleton", 160, 0.74, cold))
	var fast := cold.duplicate(); fast.tint = cold.tint * Color("c79aff")
	foes.append(CrowdRenderer.new("minion", "skeleton", 200, 0.46, fast))
	for f in foes: add_child(f)
	boss_view = CrowdRenderer.new("boss_knight", "skeleton", 1, 1.75, cold)
	add_child(boss_view)
	fx = Fx.new(); add_child(fx)
	sparks = Fx.new(true); add_child(sparks)
	if SaveGame.fancy:
		for h in heroes + [boss_view]: h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_make_batches()
	rules = RuleView.new(sim, _dungeon, _halloween)
	add_child(rules)
	_make_hud()
	_draw_world(1.0, 0.0)

func _batch(mesh: Mesh, mat: Material, cap: int, colors: bool) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.use_colors = colors
	m.multimesh.mesh = mesh
	m.multimesh.instance_count = cap
	m.multimesh.visible_instance_count = 0
	m.material_override = mat
	m.custom_aabb = AABB(Vector3(-20, -5, -80), Vector3(40, 20, 110))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func _make_batches() -> void:
	var flat := PlaneMesh.new(); flat.size = Vector2.ONE
	var glow := preload("res://shaders/glow.gdshader")
	bolts = _batch(flat, Stage.material(glow, {"streak": true}), 512, true)
	orbs = _batch(flat, Stage.material(glow, {}), 512, true)
	_bolt_buf.resize(512 * 16)
	_orb_buf.resize(512 * 16)
	coins = _batch(Stage.prop("d_coin"), Stage.atlas("dungeon", Color("ffe9b0"), {"glow": 0.45, "detail": 0.4}), COINS, false)
	_coin_buf.resize(COINS * 12)
	if level.theme == LevelData.Place.FIELDS:
		masks = _batch(Stage.prop("b_pumpkin_orange_jackolantern"), Stage.atlas("halloween", Color("ffe0c0"), {"glow": 0.22, "detail": 0.5}), MASKS, false)
		_mask_buf.resize(MASKS * 12)
	var g := Gradient.new()
	g.colors = [Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.38), Color(0, 0, 0, 0)]
	g.offsets = [0.0, 0.5, 1.0]
	var gt := GradientTexture2D.new()
	gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(.5, .5); gt.fill_to = Vector2(1, .5)
	gt.width = 64; gt.height = 64
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = gt
	var pm := PlaneMesh.new(); pm.size = Vector2.ONE
	blobs = _batch(pm, sm, BLOBS, false)
	_blob_buf.resize(BLOBS * 12)

# --- User interface -------------------------------------------------------------

func _bar(col: Color, h: float) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size.y = h
	b.max_value = 1.0
	b.step = 0.0
	var bg := StyleBoxFlat.new(); bg.bg_color = Color(Ui.NIGHT, 0.85); bg.set_corner_radius_all(int(h / 2)); bg.set_border_width_all(3); bg.border_color = Ui.NIGHT
	var fg := StyleBoxFlat.new(); fg.bg_color = col; fg.set_corner_radius_all(int(h / 2)); fg.set_border_width_all(3); fg.border_color = Ui.NIGHT
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func _make_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	root = Ui.root(layer)
	var y := Ui.safe_top(self)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_TOP_WIDE)
	v.offset_left = 26; v.offset_right = -26; v.offset_top = y
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h)
	var pause := Ui.button("II", _pause, 30)
	pause.custom_minimum_size = Vector2(76, 70)
	h.add_child(pause)
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(Ui.label(level.title, 26, Ui.PAPER, true))
	bar = _bar(Ui.GOLD, 20)
	mid.add_child(bar)
	h.add_child(mid)
	lbl_coin = Ui.label("0", 34, Ui.GOLD)
	lbl_coin.custom_minimum_size.x = 90
	lbl_coin.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(lbl_coin)
	star_row = Ui.stars(3, 34.0)
	star_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mid.add_child(star_row)
	if level.rule == LevelData.Rule.FLIGHT:
		var g := Gradient.new(); g.colors = [Color(0.92, 0.97, 1.0, 0.0), Color(0.92, 0.97, 1.0, 1.0)]
		var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(0, 1); gt.width = 4; gt.height = 64
		frost = TextureRect.new()
		frost.texture = gt
		frost.stretch_mode = TextureRect.STRETCH_SCALE
		frost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frost.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		frost.offset_top = -420
		frost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frost.modulate.a = 0.0
		root.add_child(frost)
	boss_box = VBoxContainer.new()
	boss_box.visible = false
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_box.add_child(Ui.label(level.boss_name, 36, Color("e2c4ff"), true))
	boss_bar = _bar(Ui.VIOLET, 34)
	boss_box.add_child(boss_bar)
	v.add_child(boss_box)
	lbl_msg = Ui.label("", 54, Ui.GOLD, true)
	lbl_msg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lbl_msg.offset_top = y + 118; lbl_msg.offset_left = 30; lbl_msg.offset_right = -30
	lbl_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_msg.add_theme_constant_override("outline_size", 14)
	root.add_child(lbl_msg)
	var chips := HBoxContainer.new()
	chips.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	chips.offset_top = -92; chips.offset_bottom = -34
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("separation", 34)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(chips)
	for c in 3:
		var l := Ui.label("", 30, Ui.CLS_COL[c])
		chips.add_child(l); lbl_count.append(l)
	lbl_weapon = Ui.label(Ui.t(BattleSim.WEAPONS[0]), 34, Ui.GOLD, true)
	lbl_weapon.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	lbl_weapon.offset_top = -138; lbl_weapon.offset_bottom = -90
	lbl_weapon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(lbl_weapon)
	lbl_fps = Ui.label("", 20, Ui.DIM)
	lbl_fps.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	lbl_fps.offset_top = -30; lbl_fps.offset_left = 10
	lbl_fps.visible = OS.is_debug_build()
	root.add_child(lbl_fps)
	if level.hint != "": _say(Ui.t(level.hint), 3.4)
	if SaveGame.current == 1: _say(Ui.t("Tilt the phone\nto steer your squad") if SaveGame.tilt else Ui.t("Swipe to steer\nyour squad"), 2.2)
	if SaveGame.current == 1: _next_msg = level.hint

func _say(text: String, secs := 1.8) -> void:
	lbl_msg.text = text
	_msg_t = secs

func _pause() -> void:
	if _done or get_tree().paused: return
	get_tree().paused = true
	var m := Ui.modal(root)
	m[0].process_mode = Node.PROCESS_MODE_ALWAYS
	var v: VBoxContainer = m[1]
	v.add_child(Ui.label("Pause", 52, Ui.GOLD, true))
	v.add_child(Ui.button("Continue", func():
		get_tree().paused = false
		tilt.recalibrate()
		m[0].queue_free()))
	v.add_child(Ui.button("Settings", func(): SettingsPanel.open(root, func(): pass), 28))
	v.add_child(Ui.button("To the map", _to_map, 28))

func _to_map() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/map.tscn")

func _finish() -> void:
	_done = true
	var won := sim.state == BattleSim.State.WON
	var earned := int(sim.coins)
	var bonus := SaveGame.finish(SaveGame.current, won, earned, sim.stars())
	Audio.play("win" if won else "lost")
	_result(won, earned, bonus)

func _result(won: bool, earned: int, bonus: int) -> void:
	var m := Ui.modal(root)
	var v: VBoxContainer = m[1]
	v.add_child(Ui.label(Ui.t("Victory!") if won else Ui.t("Fallen"), 64, Ui.GOLD if won else Color("e27a7a"), true))
	if won:
		var row := Ui.stars(sim.stars(), 96.0)
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(row)
		v.add_child(Ui.label(Ui.t(level.goal), 28, Ui.MOSS.lightened(0.35), true))
	else: v.add_child(Ui.label(Ui.t("%d%% of the way completed") % roundi(sim.progress() * 100), 28, Ui.PAPER, true))
	v.add_child(Ui.label(Ui.t("+%d coins\n%d skeletons smashed\nLargest squad: %d") % [earned, sim.kills, sim.peak], 32, Ui.PAPER, true))
	if bonus > 0: v.add_child(Ui.label(Ui.t("+%d coins for new stars") % bonus, 30, Ui.GOLD, true))
	if won and SaveGame.current < SaveGame.LEVELS:
		v.add_child(Ui.button("Next level", func():
			SaveGame.current += 1
			get_tree().reload_current_scene()))
		if sim.stars() < 3: v.add_child(Ui.button("Try again", func(): get_tree().reload_current_scene(), 28))
	else:
		v.add_child(Ui.button("Try again", func(): get_tree().reload_current_scene()))
	v.add_child(Ui.button("Armory", func(): UpgradePanel.open(root, func(): pass)))
	v.add_child(Ui.button("To the map", _to_map, 28))

func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel"): _pause()
	if ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
		var w := get_viewport().get_visible_rect().size.x
		sim.target_x = clampf(sim.target_x + ev.relative.x / w * 12.5, -BattleSim.HALF, BattleSim.HALF)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if root: _pause()

# --- Rendering ------------------------------------------------------------------

func _process(dt: float) -> void:
	if SaveGame.tilt and not autoplay:
		var x := tilt.update(Tilt.read_sensor(), dt, SaveGame.tilt_sens)
		if not is_nan(x): sim.target_x = x
	elif not autoplay:
		sim.target_x = clampf(sim.target_x + Tilt.keys() * 9.0 * dt, -BattleSim.HALF, BattleSim.HALF)
	_acc = minf(_acc + dt, 0.2)
	while _acc >= BattleSim.DT:
		_acc -= BattleSim.DT
		if autoplay: sim.target_x = Bot.steer(sim)
		sim.step()
		_consume()
	_draw_world(_acc / BattleSim.DT, dt)
	if not _done and sim.end_time > (2.6 if sim.state == BattleSim.State.WON else 1.4): _finish()

func _consume() -> void:
	for e in sim.events:
		var at := Vector3(e[1], 0.5, e[2])
		Audio.play(e[0])
		match e[0]:
			"kill":
				if dying.size() < 130: dying.append([e[1], e[2], e[3], 0.0])
				fx.emit(at, 2, Color("e9e2cf"), 2.6, 0.12, 0.45)
			"clash": 
				fx.emit(at, 6, Color("e9e2cf"), 3.5, 0.14, 0.5)
				if dying.size() < 70: dying.append([e[1], e[2], e[3], 0.0])
			"leak":
				sparks.emit(at, 8, Color("ff4a3a"), 3.0, 0.16, 0.5)
				if dying.size() < 70: dying.append([e[1], e[2], e[3], 0.0])
				if not _warned and sim.time > 12.0: _say(Ui.t("Let none slip past!"), 2.2)
				_warned = true
			"loss":
				fx.emit(at, mini(20, 5 * e[3]), Color("ff7a5a"), 3.5, 0.13, 0.5)
				_shake = maxf(_shake, minf(0.35, 0.06 * e[3]))
			"recruit":
				sparks.emit(at, 14, Ui.CLS_COL[e[3].cls], 3.6, 0.13, 0.7, 5.0)
			"coin": sparks.emit(at, 4, Ui.GOLD, 2.4, 0.09, 0.4)
			"burst": sparks.emit(at, 9, Color("6fe0ff"), 3.4, 0.13, 0.35, 2.0)
			"rune": sparks.emit(at + Vector3.UP, 12, Color("ffd36a"), 3.2, 0.12, 0.6)
			"chest_open", "gold_open":
				sparks.emit(at + Vector3.UP * 1.0, 46, Ui.GOLD, 5.0, 0.16, 0.9)
				fx.emit(at + Vector3.UP * 0.5, 14, Color("8a5a34"), 4.0, 0.18, 0.7)
			"arch_in":
				var here := at + ThingView.spot(mini(absi(e[3].count), 25))
				sparks.emit(here + Vector3.UP * 0.4, 7, ThingView.LIVING if e[3].count > 0 else ThingView.DEAD, 2.6, 0.13, 0.4, 2.0)
				if e[3].count < 0: fx.emit(here, 4, Color("e9e2cf"), 3.0, 0.12, 0.5)
			"arch_turn":
				for k in 24: sparks.emit(at + Vector3(cos(k * TAU / 24.0) * 1.4, 1.0 + sin(k * TAU / 24.0) * 1.4, 0.2), 1, Ui.GOLD, 2.5, 0.2, 0.6, 1.0)
			"arch_good":
				sparks.emit(at + Vector3.UP, 60, Ui.GOLD, 6.0, 0.18, 1.0)
				_say(Ui.t("+%d warriors!") % e[3], 1.4)
			"arch_bad":
				if e[3] < 0:
					sparks.emit(at + Vector3.UP, 40, ThingView.DEAD, 5.0, 0.17, 0.8)
					_say(Ui.t("The dead still hold it!"), 1.6); _shake = 0.3
			"throw": fx.toss(Vector3(e[1], 1.6, e[2]), Vector3(e[3] + randf_range(-0.6, 0.6), 0.7, -0.5), Color("e9e2cf"), 0.3, 0.55)
			"vault_open":
				fx.emit(at + Vector3.UP * 2.0, 90, Color("8a5a34"), 9.0, 0.34, 1.2)
				sparks.emit(at + Vector3.UP * 2.5, 120, Ui.GOLD, 9.0, 0.24, 1.3, 5.0)
				_shake = 0.6
			"weapon":
				# The whole squad lights up with the new weapon
				sparks.emit(at + Vector3.UP, 30, Ui.GOLD, 5.0, 0.16, 0.9)
				for k in 24: sparks.emit(Vector3(sim.sx + cos(k * TAU / 24.0) * sim.radius, 0.4, sin(k * TAU / 24.0) * sim.radius), 1, _bolt_color(), 4.0, 0.22, 0.7, 2.0)
				_glint = 1.0
				_say(Ui.t(e[3]) + "!", 1.4)
			"cell_open":
				var up := at + ThingView.cell(e[3].left, e[3].cells) * (ThingView.VAULT if e[3].kind == "vault" else 1.0)
				fx.emit(up, 18, Color("8a5a34"), 5.0, 0.2, 0.8)
				sparks.emit(up, 16, Ui.GOLD, 4.5, 0.15, 0.7)
				_shake = maxf(_shake, 0.12)
			"convoy_open":
				fx.emit(at + Vector3.UP * 0.8, 40, Color("8a5a34"), 6.0, 0.24, 0.9)
				_shake = 0.3
			"chest_crash": fx.emit(at, 30, Color("9a6a3a"), 4.5, 0.2, 0.7); _shake = 0.35
			"chip": fx.emit(at + Vector3.UP * 0.6, 5, _thing_color(e[3]), 2.6, 0.13, 0.5)
			"cage_open", "fence_open", "shatter":
				if e[0] == "cage_open" and sim.time < 12.0: _say(Ui.t("+%d warriors!") % e[3].n, 1.3)
				fx.emit(at + Vector3.UP * 0.5, 26, ThingView.ICE if e[3] is String and e[3] == "ice" else _thing_color("cage" if e[0] == "cage_open" else "fence"), 4.6, 0.17, 0.8)
				sparks.emit(at + Vector3.UP, 16, Ui.GOLD, 4.0, 0.14, 0.7)
			"rune_full": sparks.emit(at + Vector3.UP * 1.4, 30, Ui.GOLD, 4.5, 0.16, 0.8)
			"rune_good":
				sparks.emit(at + Vector3.UP, 50, Ui.GOLD, 5.5, 0.17, 1.0)
				_say(Ui.t("+%d warriors!") % e[3], 1.4)
			"rune_bad":
				sparks.emit(at + Vector3.UP, 40, Color("ff4a3a"), 5.0, 0.17, 0.8)
				_say(Ui.t("Charge it fully!"), 1.6); _shake = 0.3
			"pumpkin_open":
				sparks.emit(at + Vector3.UP * 0.6, 90, Color("ff8a28"), 8.0, 0.26, 0.8, 6.0)
				fx.emit(at + Vector3.UP * 0.6, 34, Color("f08a28"), 7.0, 0.24, 0.9)
				_shake = 0.4
			"bell_open":
				for k in 40:
					var a := k * TAU / 40.0
					sparks.emit(at + Vector3(cos(a) * 2.5, 0.8, sin(a) * 2.5), 1, Ui.GOLD, 3.0, 0.2, 0.7, 3.0)
				_shake = 0.3
			"portal": sparks.emit(at + Vector3.UP, 5, Color("b070ff"), 2.6, 0.15, 0.4, 2.0)
			"portal_open":
				sparks.emit(at + Vector3.UP * 1.4, 60, Color("b070ff"), 6.0, 0.2, 0.9)
				fx.emit(at + Vector3.UP, 20, Color("8c84a8"), 4.5, 0.2, 0.8)
			"altar_open":
				sparks.emit(at + Vector3.UP, 46, Ui.GOLD, 5.0, 0.16, 0.9)
			"altar_out": sparks.emit(at + Vector3.UP * 0.5, 14, Color("50c8b8"), 2.0, 0.16, 0.8, -2.0)
			"say": _say(Ui.t(e[3]), 2.2)
			"halt_end":
				for k in 5: sparks.emit(Vector3((k - 2) * 1.8, 1.0, -10.0), 10, Ui.GOLD, 5.0, 0.16, 0.9)
			"rescue":
				sparks.emit(at + Vector3.UP, 60, Ui.GOLD, 7.0, 0.2, 1.0)
				_say(Ui.t("Reinforcements!"), 2.0)
			"cargo":
				fx.emit(at + Vector3.UP * 0.8, 12, Color("f08a28"), 4.0, 0.2, 0.7)
				_shake = maxf(_shake, 0.18)
			"banner_hit": fx.emit(at + Vector3.UP * 1.6, 8, Ui.GOLD, 3.0, 0.14, 0.6)
			"banner_down":
				fx.emit(at + Vector3.UP * 1.4, 30, Ui.GOLD, 4.5, 0.2, 0.9)
				_shake = 0.35
				_say(Ui.t("A banner has fallen!"), 1.8)
			"ice_open":
				fx.emit(at + Vector3.UP, 46, ThingView.ICE, 7.0, 0.3, 0.9)
				sparks.emit(at + Vector3.UP, 30, ThingView.ICE, 6.0, 0.2, 0.7)
				_shake = 0.3
			"barricade_open": fx.emit(at + Vector3.UP * 0.6, 34, Color("a56c3c"), 5.0, 0.22, 0.9)
			"avalanche":
				sparks.emit(at + Vector3.UP, 90, Color("e8f2ff"), 7.0, 0.4, 1.0, 5.0)
				_shake = 0.6
				_say(Ui.t("The avalanche has caught you!"), 1.8)
			"boss":
				lbl_msg.offset_top += 130      # below the name and the bar of the boss
				boss_box.visible = true
				_say(Ui.t(e[3]), 2.4)
			"boss_hit": sparks.emit(at + Vector3.UP * randf_range(0.6, 2.2), 1, Color("ffe6a0"), 2.0, 0.12, 0.25)
			"blast":
				_shake = 0.45
				if e[3] == 0: sparks.emit(at, 50, Ui.VIOLET, 5.5, 0.18, 0.7)
				else:
					for k in 9: sparks.emit(Vector3(e[1], 0.2, -k * 1.8 + 1.0), 6, Color("c79aff"), 4.0, 0.2, 0.6)
			"boss_dead": sparks.emit(at + Vector3.UP * 2.0, 120, Color("e6d4ff"), 7.0, 0.24, 1.3); _shake = 0.6
	sim.events.clear()

func _thing_color(kind: String) -> Color:
	match kind:
		"cage": return ThingView.BARS[level.theme]
		"pumpkin": return Color("f08a28")
		"fence": return Color("8a6a4a")
		"bell": return Ui.GOLD
		"rune": return Color("ffd36a")
		"ice": return ThingView.ICE
		"barricade": return Color("a56c3c")
	return Color("9a94b0")

func _blob(n: int, x: float, z: float, s: float) -> int:
	if n >= BLOBS: return n
	var o := n * 12
	_blob_buf[o] = s; _blob_buf[o + 3] = x
	_blob_buf[o + 5] = 1.0; _blob_buf[o + 7] = 0.07
	_blob_buf[o + 10] = s * 0.8; _blob_buf[o + 11] = z
	return n + 1

func _draw_world(a: float, dt: float) -> void:
	var s := sim
	var scroll := s.scroll
	var off := (a - 1.0) * BattleSim.DT * scroll     ## offset between two ticks
	stage.scroll_to(s.travelled + off)
	var nb := 0
	# Squad
	var px := lerpf(s.psx, s.sx, a)
	_lean = lerpf(_lean, clampf((s.sx - s.psx) * 3.0, -0.6, 0.6), minf(1.0, dt * 10.0))
	var n := s.slot_x.size()
	var old := member_x.size()
	if old != n:
		member_x.resize(n); member_z.resize(n)
		for k in range(old, n): member_x[k] = s.slot_x[k] * 2.0; member_z[k] = s.slot_z[k] + 1.4
	var ease_k := minf(1.0, dt * 7.0)
	for h in heroes: h.begin()
	var won := s.state == BattleSim.State.WON
	for k in n:
		member_x[k] = lerpf(member_x[k], s.slot_x[k], ease_k)
		member_z[k] = lerpf(member_z[k], s.slot_z[k], ease_k)
		var h := heroes[s.slot_cls[k]]
		var anim: Vector2i = h.anims["cheer" if won else ("run" if scroll > 0.5 else "idle")]
		var x := px + member_x[k]
		h.add(x, 0.0, member_z[k], anim, float(k * 5 % 13), 0.0, 1.0 if won else -1.0)
		nb = _blob(nb, x, member_z[k], 0.95)
	# Recruits: at a campfire, locked behind a fence or running to the squad
	var waiting := []
	for r in s.recruits:
		var z: float = r.z + off
		var h := heroes[r.cls]
		if r.free or r.pen != 0:
			h.add(r.x, 0.0, z, h.anims["run" if r.free else "cheer"], r.id * 3.0)
			nb = _blob(nb, r.x, z, 0.95)
			continue
		waiting.append(r)
		for k in r.n:
			var x: float = r.x + (0.0 if r.n == 1 else (k - 0.5) * 0.8)
			h.add(x, 0.0, z, h.anims["cheer"], x * 3.0)
			nb = _blob(nb, x, z, 0.95)
		if not camps.has(r.id): camps[r.id] = _make_camp(r)
		camps[r.id].position = Vector3(r.x, 0, z)
	_prune(camps, waiting)
	var haulers := []
	var waiting_foes := []
	for t in s.things:
		if not thing_nodes.has(t.id):
			thing_nodes[t.id] = ThingView.new(t, level.theme, _dungeon, _halloween)
			add_child(thing_nodes[t.id])
		var z: float = t.z + off
		var view: ThingView = thing_nodes[t.id]
		var moved: float = z - view.position.z if view.has_meta("seen") else 0.0
		view.set_meta("seen", true)
		view.position = Vector3(t.x, 0, z)
		view.show_state(t, dt, scroll * dt - moved)
		if t.kind == "cage" or (t.kind == "altar" and t.gift == "warriors"):
			var h := heroes[t.cls]
			var many := mini(t.n, 10)        # there is no room for more, and every figure costs
			for k in many:
				var r: float = 0.0 if many == 1 else minf(0.36 + 0.05 * many, 0.8) * (1.0 if k % 3 else 0.45)
				h.add(t.x + cos(k * TAU / many + 0.5) * r, view.lift if t.kind == "cage" else 0.42 + view.body.position.y, z + sin(k * TAU / many + 0.5) * r * 0.8, h.anims.cheer, t.id * 3.0 + k * 5.0)
		if t.kind == "arch":
			# Whoever has been called stands in the arch, or the dead who still hold it
			for k in mini(absi(t.count), 25):
				var at := ThingView.spot(k)
				if t.count > 0: heroes[t.cls].add(t.x + at.x, view.body.position.y, z + at.z, heroes[t.cls].anims.cheer, t.id * 3.0 + k * 5.0)
				else: waiting_foes.append(Vector3(t.x + at.x, view.body.position.y, z + at.z))
		if not view.wheels.is_empty() and t.kind != "convoy" and t.kind != "vault":
			# Two skeletons haul the cart away from the squad, or push it towards a squad that stands still
			var away: bool = scroll > absf(t.pace) or t.pace < 0.0
			for k: float in [-0.4, 0.4]: haulers.append([t.x + k, z - 2.1, -1.0 if away else 1.0, absf(scroll * dt - moved) > 0.2 * dt])
		if t.kind == "vault":
			for c in t.left:
				var at := ThingView.cell(c, t.cells) * ThingView.VAULT
				for k in 4: heroes[(t.cls + c) % 3 if t.cells > 1 else t.cls].add(t.x + at.x + (k - 1.5) * 0.42, at.y + 0.1, z + (k % 2) * 0.5 - 0.2, heroes[(t.cls + c) % 3].anims.cheer, c * 7.0 + k * 5.0)
			nb = _blob(nb, t.x, z, 8.0)
		if t.kind == "convoy":
			var many := mini(t.n, 2 if z < -32.0 else 3)
			for c in t.left:
				var at := ThingView.cell(c, t.cells)
				for k in many: heroes[t.cls].add(t.x + at.x + (k - (many - 1) * 0.5) * 0.36, at.y, z + (k % 2) * 0.3 - 0.1, heroes[t.cls].anims.cheer, t.id * 3.0 + c * 7.0 + k * 5.0, 0.0, 1.0, 0.85)
			nb = _blob(nb, t.x, z, 4.6)
		if t.kind == "ice" and t.n > 0:
			# Frozen in the middle of a movement
			for k in t.n: heroes[t.cls].add(t.x + (k % 4 - (mini(t.n, 4) - 1) * 0.5) * 0.62, 0.0, z + 0.1 - (k / 4) * 0.7, heroes[t.cls].anims.cheer, float(k * 7 % 20), 0.35, 1.0, 1.0, true)
		if t.kind in ["cage", "rune", "pumpkin"]: nb = _blob(nb, t.x, z, 2.8)
	_prune(thing_nodes, s.things)
	rules.update(s, a, off, dt)
	if not s.wagon.is_empty():
		# Two farmers pull the wagon
		var wx := lerpf(s.wagon.px, s.wagon.x, a)
		for k: float in [-0.4, 0.4]: heroes[0].add(wx + k, 0.0, s.wagon.z - 2.0, heroes[0].anims["run" if scroll > 0.5 else "idle"], k * 9.0, 0.0, -1.0)
		nb = _blob(nb, wx, s.wagon.z, 3.6)
	if s.chase != INF:
		var near := clampf(1.0 - s.chase / BattleSim.CHASE, 0.0, 1.0)
		frost.modulate.a = lerpf(frost.modulate.a, near * near * 0.9 if s.state == BattleSim.State.RUN else 0.0, minf(1.0, dt * 4.0))
		if s.state == BattleSim.State.RUN and s.chase < 8.0:
			_shake = maxf(_shake, 0.12 * near)
			for k in 2: sparks.emit(Vector3(randf_range(-5.0, 5.0), 0.6, rules.front(s) - 0.6), 1, Color("dcecff"), 3.0, 0.3, 0.6, 5.0)
	for h in heroes: h.finish()
	# Enemies
	for f in foes: f.begin()
	var w0: Vector2i = foes[0].anims.walk
	var w1: Vector2i = foes[1].anims.walk
	var w2: Vector2i = foes[2].anims.run
	var heads := 0
	for i in s.en:
		var x := lerpf(s.epx[i], s.ex[i], a)
		var z := lerpf(s.epz[i], s.ez[i], a)
		var ty := s.ety[i]
		foes[ty].add(x, 0.0, z, w0 if ty == 0 else (w1 if ty == 1 else w2), (s.eoff[i] + 1.0) * 12.0, s.eflash[i], 1.0, s.esize[i])
		if z > -34.0: nb = _blob(nb, x, z, 1.3 if ty == 1 else 0.9)
		if masks and heads < MASKS and ty != 2:
			# Pumpkin instead of a skull, nodding a little
			var o := heads * 12
			var k := 0.62 if ty == 1 else 0.42
			var nod := sin(Time.get_ticks_msec() * 0.008 + s.eoff[i] * 9.0) * 0.18
			_mask_buf[o] = k * cos(nod); _mask_buf[o + 1] = -k * sin(nod); _mask_buf[o + 3] = x
			_mask_buf[o + 4] = k * sin(nod); _mask_buf[o + 5] = k * cos(nod); _mask_buf[o + 7] = 1.0 if ty == 1 else 0.66
			_mask_buf[o + 10] = k; _mask_buf[o + 11] = z + 0.05
			heads += 1
	# Two brutes pull every prison wagon
	for t in s.things:
		if t.kind == "convoy" and t.has("pace"):
			for k: float in [-0.5, 0.5]: foes[1].add(t.x + k, 0.0, t.z + off - 2.4, w1, k * 9.0, 0.0, -1.0 if scroll > t.pace else 1.0, 0.8)
	for h in haulers: foes[0].add(h[0], 0.0, h[1], w0, h[0] * 9.0, 0.0, h[2], 1.0, not h[3])
	for f: Vector3 in waiting_foes: foes[0].add(f.x, f.y, f.z, w0, f.x * 9.0 + f.z)
	if masks:
		if heads > 0: masks.multimesh.buffer = _mask_buf
		masks.multimesh.visible_instance_count = heads
	for i in range(dying.size() - 1, -1, -1):
		var d: Array = dying[i]
		d[3] += dt
		d[1] += scroll * dt
		if d[3] > 0.6: dying.remove_at(i)
		else: foes[d[2]].add(d[0], -maxf(0.0, d[3] - 0.42) * 2.0, d[1], foes[d[2]].anims.death, d[3] * 26.0, maxf(0.0, 0.7 - d[3] * 5.0), 1.0, 1.0, true)
	for f in foes: f.finish()
	# Boss
	boss_view.begin()
	if not s.boss.is_empty():
		var b := s.boss
		var bx := lerpf(b.px, b.x, a); var bz := lerpf(b.pz, b.z, a)
		if b.anim == "death":
			boss_view.add(bx, 0.0, bz, boss_view.anims.death, s.end_time * 12.0, 0.0, 1.0, 1.0, true)
		elif b.anim == "walk":
			boss_view.add(bx, 0.0, bz, boss_view.anims.walk, 0.0, b.flash * 0.5)
		else:
			boss_view.add(bx, 0.0, bz, boss_view.anims[b.anim], b.anim_t * 15.0, b.flash * 0.5, 1.0, 1.0, true)
		nb = _blob(nb, bx, bz, 3.6)
		boss_bar.value = clampf(b.hp / b.max, 0.0, 1.0)
	boss_view.finish()
	# Walls, warning areas
	for w in s.walls:
		if not wall_nodes.has(w.id): wall_nodes[w.id] = _make_wall(w)
		wall_nodes[w.id].position.z = w.z + off
	_prune(wall_nodes, s.walls)
	for h in s.hazards:
		if not hazard_nodes.has(h.id): hazard_nodes[h.id] = _make_hazard(h)
		(hazard_nodes[h.id].material_override as ShaderMaterial).set_shader_parameter("fill", 1.0 - h.t / h.max)
	_prune(hazard_nodes, s.hazards)
	_draw_bolts(a)
	_draw_coins(off)
	if nb > 0: blobs.multimesh.buffer = _blob_buf
	blobs.multimesh.visible_instance_count = nb
	fx.advance(dt, scroll)
	sparks.advance(dt, scroll)
	# Camera follows slightly and shakes on hits
	_shake = maxf(0.0, _shake - dt * 1.2)
	var back := clampf(s.radius * 0.35, 0.0, 1.2)
	cam.position = Vector3(px * 0.35 + randf_range(-1, 1) * _shake * 0.4, 9.9 + back, 10.4 + back) + Vector3.UP * randf_range(-1, 1) * _shake * 0.3
	cam.rotation = Vector3(deg_to_rad(-31.5), 0, -_lean * 0.03)
	# HUD
	bar.value = s.progress()
	# What the squad would get right now
	star_row.set_meta("lit", 1 + int(s.score() >= level.star_at.x) + int(s.score() >= level.star_at.y))
	star_row.queue_redraw()
	boss_box.visible = not s.boss.is_empty()
	lbl_coin.text = str(int(s.coins))
	for c in 3:
		lbl_count[c].visible = s.count[c] > 0
		lbl_count[c].text = "%s %d" % [Ui.t(Ui.CLS_NAME[c]), s.count[c]]
	_glint = maxf(0.0, _glint - dt * 1.5)
	lbl_weapon.text = Ui.t(BattleSim.WEAPONS[mini(s.weapon, BattleSim.WEAPONS.size() - 1)])
	lbl_weapon.modulate = _bolt_color().lerp(Color.WHITE, 0.25 + 0.75 * _glint)
	_msg_t -= dt
	if _msg_t < -0.2 and _next_msg != "":
		_say(Ui.t(_next_msg), 3.0)
		_next_msg = ""
	lbl_msg.modulate.a = clampf(_msg_t * 3.0, 0.0, 1.0)
	if lbl_fps.visible: lbl_fps.text = "%d FPS  %d enemies" % [Engine.get_frames_per_second(), s.en]

## Removes nodes whose entry has disappeared from the simulation.
func _prune(nodes: Dictionary, alive: Array) -> void:
	for k in nodes.keys():
		var found := false
		for x in alive:
			if x.id == k: found = true; break
		if not found:
			nodes[k].queue_free()
			nodes.erase(k)

func _bolt_color() -> Color:
	return Color(BOLTS[mini(sim.weapon, BOLTS.size() - 1)][0])

func _draw_bolts(a: float) -> void:
	var s := sim
	var own := _bolt_color()
	var thick: float = BOLTS[mini(s.weapon, BOLTS.size() - 1)][1]
	var nb := 0
	var no := 0
	for i in s.bn:
		var z := lerpf(s.bpz[i], s.bz[i], a)
		var k := s.bkind[i]
		var c: Color = own if k == 0 else (Color("ffc860") if k == 1 else Color("5fd8ff"))
		# Mages throw round orbs, everyone else fires streaks
		if k == 2:
			_put_glow(_orb_buf, no, s.bx[i], z, 1.5, 1.5, c); no += 1
		else:
			_put_glow(_bolt_buf, nb, s.bx[i], z + 0.4, 0.42 * thick if k == 0 else 0.8, 2.1 * sqrt(thick) if k == 0 else 1.1, c); nb += 1
	if nb > 0: bolts.multimesh.buffer = _bolt_buf
	if no > 0: orbs.multimesh.buffer = _orb_buf
	bolts.multimesh.visible_instance_count = nb
	orbs.multimesh.visible_instance_count = no

func _put_glow(buf: PackedFloat32Array, n: int, x: float, z: float, w: float, l: float, c: Color) -> void:
	var o := n * 16
	buf[o] = w; buf[o + 3] = x
	buf[o + 5] = 1.0; buf[o + 7] = 0.62
	buf[o + 10] = l; buf[o + 11] = z
	buf[o + 12] = c.r; buf[o + 13] = c.g; buf[o + 14] = c.b; buf[o + 15] = 1.0

func _draw_coins(off: float) -> void:
	var n := mini(sim.pickups.size(), COINS)
	var t := Time.get_ticks_msec() * 0.004
	for i in n:
		var c: Dictionary = sim.pickups[i]
		var o := i * 12
		# Coin stands upright and spins
		var ca := cos(t + i) * 2.0
		var sa := sin(t + i) * 2.0
		_coin_buf[o] = ca; _coin_buf[o + 1] = sa; _coin_buf[o + 2] = 0.0; _coin_buf[o + 3] = c.x
		_coin_buf[o + 4] = 0.0; _coin_buf[o + 5] = 0.0; _coin_buf[o + 6] = 2.0; _coin_buf[o + 7] = 0.5
		_coin_buf[o + 8] = sa; _coin_buf[o + 9] = -ca; _coin_buf[o + 10] = 0.0; _coin_buf[o + 11] = c.z + off
	if n > 0: coins.multimesh.buffer = _coin_buf
	coins.multimesh.visible_instance_count = n

func _part(parent: Node3D, id: String, at: Vector3, s := 1.0, rot := 0.0) -> MeshInstance3D:
	var m := Stage._mi(Stage.prop(id), _dungeon)
	m.transform = Stage._t(at.x, at.y, at.z, rot, s)
	if SaveGame.fancy: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(m)
	return m

func _make_camp(r: Dictionary) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var side := signf(r.x) if r.x != 0.0 else 1.0
	_part(n, "d_trunk_medium_A", Vector3(-side * 0.95, 0, 0.25), 0.42, 0.6)
	var f := Stage.flame(0.95)
	f.position = Vector3(-side * 0.95, 0.12, 0.25)
	n.add_child(f)
	var glow := Stage.light_patch(2.6, Color(1.0, 0.5, 0.18, 0.5))
	glow.position = f.position + Vector3(0, 0.02, 0)
	n.add_child(glow)
	_part(n, "d_banner_shield_yellow", Vector3(side * 0.95, -0.3, -0.3), 0.55)
	var l := Label3D.new()
	l.text = "+%d" % r.n
	l.font = preload("res://assets/fonts/lilita_one_regular.ttf")
	l.font_size = 110; l.outline_size = 30
	l.pixel_size = 0.0085
	l.modulate = Ui.CLS_COL[r.cls]; l.outline_modulate = Ui.NIGHT
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = Vector3(0, 1.95, 0)
	n.add_child(l)
	return n

func _make_wall(w: Dictionary) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	if w.x0 > -4.9 and w.x1 < 4.9:
		var steps := int(w.len / 3.6)
		for k in steps + 1:
			_part(n, "d_wall" if k % 2 == 0 else "d_wall_cracked", Vector3(0, -2.2, -1.8 - k * (w.len - 3.6) / maxf(1, steps)), 0.92, PI / 2)
		_part(n, "d_pillar", Vector3(0, -1.6, -0.3), 0.8)
	else:
		var side: float = -1.0 if w.x0 < -4.9 else 1.0
		var inner: float = w.x1 if side < 0 else w.x0
		for z in [-0.6, -w.len + 0.6]:
			_part(n, "d_wall_broken", Vector3(inner + side * 1.9, -1.9, z), 0.95)
		_part(n, "d_pillar", Vector3(inner + side * 0.5, -1.5, -w.len / 2), 0.85)
		_part(n, "d_crates_stacked", Vector3(inner + side * 2.4, 0, -w.len / 2), 0.8)
	return n

func _make_hazard(h: Dictionary) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(h.r * 2, h.r * 2) if h.kind == 0 else Vector2(h.r * 2, 26)
	m.mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/hazard.gdshader")
	mat.set_shader_parameter("lane", h.kind == 1)
	m.material_override = mat
	m.position = Vector3(h.x, 0.12, 0.0 if h.kind == 0 else -7.0)
	add_child(m)
	return m
