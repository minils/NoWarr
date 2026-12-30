extends SceneTree
## Drives the game with real touch events: map -> level 1 -> swipe -> pause -> settings -> map.
## xvfb-run -a godot --path . --audio-driver Dummy --resolution 360x780 -s tests/ui_flow.gd
var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func ok(c: bool, what: String) -> void:
	print("ok      " if c else "FAIL    ", what)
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
	g.set_language("en")
	change_scene_to_file("res://scenes/map.tscn")
	await wait(5)
	await tap(button("Armory"))
	await tap(button("40"))
	ok(g.up.damage == 1 and g.coins == 60, "Upgrade bought by tapping")
	await tap(button("Done"))
	await tap(button("Settings"))
	ok(button("Unlock all levels") != null, "Test builds can unlock all levels")
	await tap(button("English"))
	ok(g.lang == "de" and current_scene.coin_label.text == "60 coins", "Language switched to German")
	ok(button("Kippen") == null and button("Wischen") != null, "Settings are shown in German")
	await tap(button("Done"))
	ok(current_scene.coin_label.text == "60 Münzen", "Map is shown in German")
	g.set_language("en")
	await tap(button("2"))
	ok(button("Set out") == null, "Locked level does not open")
	await tap(button("1"))
	ok(button("Set out") != null, "Level 1 opens the dialog")
	await tap(button("Set out"))
	await wait(5)
	ok(current_scene.name == "battle", "Battle starts")
	var p := Vector2(360, 1100)
	await touch(p, true)
	for i in 6:
		var d := InputEventScreenDrag.new()
		d.relative = root.get_final_transform().basis_xform(Vector2(30, 0)); p.x += 30
		d.position = root.get_final_transform() * p
		Input.parse_input_event(d)
		await wait(1)
	await touch(p, false)
	ok(current_scene.sim.target_x > 2.0, "Swiping steers right (%.2f)" % current_scene.sim.target_x)
	await key(KEY_LEFT, true)
	await wait(20)
	ok(current_scene.sim.target_x < 3.0, "Arrow key steers left (%.2f)" % current_scene.sim.target_x)
	await key(KEY_LEFT, false)
	await key(KEY_ESCAPE, true)
	await key(KEY_ESCAPE, false)
	ok(paused, "Pause stops the game")
	await tap(button("Settings"))
	await tap(button("Swipe"))
	ok(g.tilt, "Tilting can be enabled while paused")
	await tap(button("Done"))
	await tap(button("Continue"))
	ok(not paused, "Continue resumes")
	await wait(30)      # the sensor first averages the starting pose
	await key(KEY_RIGHT, true)
	await wait(40)
	ok(current_scene.sim.target_x > 3.0, "Simulated tilting steers right (%.2f)" % current_scene.sim.target_x)
	await key(KEY_RIGHT, false)
	current_scene.sim.hurt(999)
	for i in 400:
		await process_frame
		if button("Try again"): break
	ok(button("Try again") != null, "Defeat shows the result")
	await tap(button("To the map"))
	await wait(4)
	ok(current_scene.name == "map", "Back to the map")
	await tap(button("Settings"))
	await tap(button("Unlock all levels"))
	await wait(6)
	ok(g.unlocked == 11 and not current_scene.buttons[9].disabled, "All levels are open")
	# A victory shows its stars
	g.current = 3
	change_scene_to_file("res://scenes/battle.tscn")
	await wait(5)
	current_scene.sim.kills = 10; current_scene.sim.blasted = 10
	current_scene.sim._win()
	for i in 400:
		await process_frame
		if button("Next level"): break
	ok(button("Next level") != null and g.stars[2] == 3, "Victory earns stars (%d)" % g.stars[2])
	await tap(button("To the map"))
	await wait(4)
	ok(current_scene.name == "map" and current_scene.buttons[2].get_child_count() > 0, "The map shows them")
	DirAccess.remove_absolute(g.path)
	quit(1 if fails else 0)
