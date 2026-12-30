extends SceneTree
## Bedient das Spiel mit echten Touch-Ereignissen: Karte -> Level 1 -> wischen -> Pause -> Einstellungen -> Karte.
## xvfb-run -a godot --path . --audio-driver Dummy --resolution 360x780 -s tests/ui_flow.gd
var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func ok(c: bool, what: String) -> void:
	print("ok      " if c else "FEHLER  ", what)
	if not c: fails += 1

func wait(n: int) -> void:
	for i in n: await process_frame

func touch(pos: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * pos; e.pressed = down
	Input.parse_input_event(e)
	await wait(2)

func tap(c: Control) -> void:
	var p := c.get_global_rect().get_center()
	await touch(p, true)
	await touch(p, false)
	await wait(3)

func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code; e.physical_keycode = code; e.pressed = down
	Input.parse_input_event(e)
	await wait(2)

func button(text: String) -> Button:
	var found: Button = null
	for b in root.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree() and not b.is_queued_for_deletion(): found = b
	return found

func _run() -> void:
	await process_frame
	var g := root.get_node("SaveGame")
	g.path = "user://flow.json"; g.unlocked = 1; g.current = 1; g.coins = 100; g.tilt = false
	change_scene_to_file("res://scenes/map.tscn")
	await wait(5)
	await tap(button("Rüstkammer"))
	await tap(button("40"))
	ok(g.up.damage == 1 and g.coins == 60, "Upgrade per Tippen gekauft")
	await tap(button("Fertig"))
	await tap(button("2"))
	ok(button("Aufbrechen") == null, "Gesperrtes Level öffnet nicht")
	await tap(button("1"))
	ok(button("Aufbrechen") != null, "Level 1 öffnet das Fenster")
	await tap(button("Aufbrechen"))
	await wait(5)
	ok(current_scene.name == "battle", "Kampf startet")
	var p := Vector2(360, 1100)
	await touch(p, true)
	for i in 6:
		var d := InputEventScreenDrag.new()
		d.relative = root.get_final_transform().basis_xform(Vector2(30, 0)); p.x += 30
		d.position = root.get_final_transform() * p
		Input.parse_input_event(d)
		await wait(1)
	await touch(p, false)
	ok(current_scene.sim.target_x > 2.0, "Wischen lenkt nach rechts (%.2f)" % current_scene.sim.target_x)
	await key(KEY_LEFT, true)
	await wait(20)
	ok(current_scene.sim.target_x < 3.0, "Pfeiltaste lenkt nach links (%.2f)" % current_scene.sim.target_x)
	await key(KEY_LEFT, false)
	await key(KEY_ESCAPE, true)
	await key(KEY_ESCAPE, false)
	ok(paused, "Pause hält an")
	await tap(button("Einstellungen"))
	await tap(button("Wischen"))
	ok(g.tilt, "Kippen lässt sich in der Pause einschalten")
	await tap(button("Fertig"))
	await tap(button("Weiter"))
	ok(not paused, "Weiter läuft")
	await wait(30)      # Sensor mittelt zuerst die Ausgangshaltung
	await key(KEY_RIGHT, true)
	await wait(40)
	ok(current_scene.sim.target_x > 3.0, "Simuliertes Kippen lenkt nach rechts (%.2f)" % current_scene.sim.target_x)
	await key(KEY_RIGHT, false)
	current_scene.sim.hurt(999)
	for i in 400:
		await process_frame
		if button("Noch einmal"): break
	ok(button("Noch einmal") != null, "Niederlage zeigt Ergebnis")
	await tap(button("Zur Karte"))
	await wait(4)
	ok(current_scene.name == "map", "Zurück zur Karte")
	DirAccess.remove_absolute(g.path)
	quit(1 if fails else 0)
