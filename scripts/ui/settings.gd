class_name SettingsPanel
## Window for sound, controls and language. Reachable from the map and from the pause menu.

static func open(parent: Control, closed: Callable) -> void:
	var m := Ui.modal(parent, 620.0)
	m[0].process_mode = Node.PROCESS_MODE_ALWAYS
	_fill(m[0], m[1], closed)

static func _fill(shade: Control, v: VBoxContainer, closed: Callable) -> void:
	for c in v.get_children(): c.queue_free()
	var again := func():
		SaveGame.save_game()
		_fill(shade, v, closed)
	v.add_child(Ui.label("Settings", 52, Ui.GOLD, true))
	_row(v, Ui.t("Language"), SaveGame.LANGUAGES[SaveGame.lang], func():
		var all := SaveGame.LANGUAGES.keys()
		SaveGame.set_language(all[(all.find(SaveGame.lang) + 1) % all.size()])
		again.call())
	_row(v, Ui.t("Sound"), Ui.t("on") if SaveGame.sound else Ui.t("off"), func():
		SaveGame.sound = not SaveGame.sound
		Audio.apply()
		again.call())
	_row(v, Ui.t("Graphics"), Ui.t("High") if SaveGame.fancy else Ui.t("Low"), func():
		SaveGame.fancy = not SaveGame.fancy
		Ui.apply_quality(v.get_viewport())
		again.call())
	_row(v, Ui.t("Controls"), Ui.t("Tilt") if SaveGame.tilt else Ui.t("Swipe"), func():
		SaveGame.tilt = not SaveGame.tilt
		again.call())
	if SaveGame.tilt:
		_row(v, Ui.t("Sensitivity"), Ui.t("%d of 5") % SaveGame.tilt_sens, func():
			SaveGame.tilt_sens = SaveGame.tilt_sens % 5 + 1
			again.call())
		var ok := Tilt.read_sensor().length() > 1.0
		v.add_child(Ui.label(Ui.t("Tilt the phone left or right.\nYour pose at the start is the center.") if ok
			else Ui.t("No motion sensor found.\nSwiping still works."), 24, Ui.DIM, true))
	# For trying things out: only in test builds and only on the map
	if OS.is_debug_build() and v.get_tree().current_scene.name == "map" and SaveGame.unlocked <= SaveGame.LEVELS:
		v.add_child(Ui.button("Unlock all levels", func():
			SaveGame.unlocked = SaveGame.LEVELS + 1
			SaveGame.save_game()
			v.get_tree().reload_current_scene(), 28))
	v.add_child(Ui.button("Done", func():
		shade.queue_free()
		closed.call()))

static func _row(v: VBoxContainer, title: String, value: String, action: Callable) -> void:
	var h := HBoxContainer.new()
	var l := Ui.label(title, 34)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var b := Ui.button(value, action, 30)
	b.custom_minimum_size = Vector2(220, 80)
	h.add_child(b)
	v.add_child(h)
