class_name SettingsPanel
## Fenster für Ton und Steuerung. Erreichbar von der Karte und aus der Pause.

static func open(parent: Control, closed: Callable) -> void:
	var m := Ui.modal(parent, 620.0)
	m[0].process_mode = Node.PROCESS_MODE_ALWAYS
	_fill(m[0], m[1], closed)

static func _fill(shade: Control, v: VBoxContainer, closed: Callable) -> void:
	for c in v.get_children(): c.queue_free()
	var again := func():
		SaveGame.save_game()
		_fill(shade, v, closed)
	v.add_child(Ui.label("Einstellungen", 52, Ui.GOLD, true))
	_row(v, "Ton", "an" if SaveGame.sound else "aus", func():
		SaveGame.sound = not SaveGame.sound
		Audio.apply()
		again.call())
	_row(v, "Steuerung", "Kippen" if SaveGame.tilt else "Wischen", func():
		SaveGame.tilt = not SaveGame.tilt
		again.call())
	if SaveGame.tilt:
		_row(v, "Empfindlichkeit", "%d von 5" % SaveGame.tilt_sens, func():
			SaveGame.tilt_sens = SaveGame.tilt_sens % 5 + 1
			again.call())
		var ok := Tilt.read_sensor().length() > 1.0 or not OS.has_feature("mobile")
		v.add_child(Ui.label("Kippe das Handy nach links oder rechts.\nDie Haltung beim Start gilt als Mitte." if ok
			else "Kein Bewegungssensor gefunden.\nWischen funktioniert weiterhin.", 24, Ui.DIM, true))
	v.add_child(Ui.button("Fertig", func():
		shade.queue_free()
		closed.call()))

static func _row(v: VBoxContainer, name: String, value: String, action: Callable) -> void:
	var h := HBoxContainer.new()
	var l := Ui.label(name, 34)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var b := Ui.button(value, action, 30)
	b.custom_minimum_size = Vector2(220, 80)
	h.add_child(b)
	v.add_child(h)
