extends SceneTree
## Preview images: xvfb-run godot --path . -s tests/shot.gd -- <scene> <level> <seconds,...> <output folder>
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_run.call_deferred(a[0], int(a[1]), a[2].split(","), a[3])

func _run(scene: String, lv: int, times: PackedStringArray, out: String) -> void:
	await process_frame
	var g := root.get_node("SaveGame")
	g.path = "user://shot.json"
	g.current = lv; g.unlocked = lv; g.coins = 140
	change_scene_to_file("res://scenes/%s.tscn" % scene)
	await process_frame
	await process_frame
	var s := current_scene
	if scene == "battle":
		s.autoplay = true
		s.sim.mul_damage = 1.0 + lv * 0.15
	for t in times:
		if scene == "battle":
			while s.sim.time < float(t) - 0.4 and s.sim.state < 2:
				s.sim.target_x = load("res://scripts/sim/bot.gd").steer(s.sim)
				s.sim.events.clear(); s.sim.step()
		for i in 14: await process_frame
		if scene == "map" and float(t) > 0: s._choose(lv)
		if scene == "map" and float(t) < 0:
			g.tilt = true
			load("res://scripts/ui/settings.gd").open(s.root, func(): pass)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%d_%s.png" % [out, scene, lv, t])
	quit()
