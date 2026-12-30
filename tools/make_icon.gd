extends SceneTree
## Rendert das App-Icon aus der eigenen Spielszene: xvfb-run godot --path . -s tools/make_icon.gd
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 512); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.own_world_3d = true
	root.add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("3a2a6a")
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var moon := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 1.45; sm.height = 2.9; moon.mesh = sm
	var mm := StandardMaterial3D.new(); mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mm.albedo_color = Color("f2b84b"); moon.material_override = mm
	moon.position = Vector3(0, 1.75, -3); vp.add_child(moon)
	var warm := {"light_col": Color("fff0d0"), "rim_col": Color("c79a3a"), "shade_col": Color("5a5478")}
	for e in [["knight", -0.95, -0.7, 0.9], ["mage", 0.95, -0.7, 0.9], ["archer", 0.0, 0.3, 1.0]]:
		var r = load("res://scripts/view/crowd_renderer.gd").new(e[0], e[0], 1, 1.0, warm)
		vp.add_child(r); r.begin(); r.add(e[1], 0, e[2], r.anims["idle"], 0.0, 0.0, 1.0, e[3], true); r.finish()
	var c := Camera3D.new(); c.fov = 32; c.position = Vector3(0, 2.0, 5.9); c.rotation_degrees.x = -4; vp.add_child(c)
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("res://assets/tex/icon.png")
	# Adaptives Icon: weiter weg, weil Launcher den Rand abschneiden
	vp.size = Vector2i(432, 432); c.fov = 47
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("res://assets/tex/icon_adaptive.png")
	quit()
