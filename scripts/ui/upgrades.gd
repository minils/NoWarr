class_name UpgradePanel
## Fenster, in dem man Münzen gegen dauerhafte Verbesserungen tauscht.

static func open(parent: Control, closed: Callable) -> void:
	var m := Ui.modal(parent, 640.0)
	_fill(m[0], m[1], closed)

static func _fill(shade: Control, v: VBoxContainer, closed: Callable) -> void:
	for c in v.get_children(): c.queue_free()
	v.add_child(Ui.label("Rüstkammer", 52, Ui.GOLD, true))
	v.add_child(Ui.label("%d Münzen" % SaveGame.coins, 34, Ui.PAPER, true))
	for id: String in SaveGame.UPGRADES:
		var u: Dictionary = SaveGame.UPGRADES[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 0)
		text.add_child(Ui.label("%s  %d/%d" % [u.name, SaveGame.up[id], u.max], 32))
		text.add_child(Ui.label(u.text, 23, Ui.DIM))
		row.add_child(text)
		var full: bool = SaveGame.up[id] >= u.max
		var b := Ui.button("voll" if full else str(SaveGame.cost(id)), func():
			if SaveGame.buy(id): Audio.play("recruit")
			_fill(shade, v, closed))
		b.custom_minimum_size = Vector2(150, 84)
		b.disabled = full or SaveGame.coins < SaveGame.cost(id)
		row.add_child(b)
		v.add_child(row)
	v.add_child(Ui.button("Fertig", func():
		shade.queue_free()
		closed.call()))
