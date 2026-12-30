extends SceneTree
## Bakes KayKit figures (mesh + animation) into position/normal textures and
## KayKit props into plain meshes.
## Usage: godot --headless --path . -s tools/bake_crowd.gd -- <folder-with-kaykit-packs>

const FPS := 15.0
const OUT := "res://assets/baked/"

var packs := ""

func _initialize() -> void:
	packs = OS.get_cmdline_user_args()[0]
	_run.call_deferred()

func _run() -> void:
	var adv := _find("KayKit-Character-Pack-Adventures", "Characters/gltf/")
	var ske := _find("KayKit-Character-Pack-Skeletons", "Characters/gltf/")
	await _bake("archer", adv + "Rogue_Hooded.glb", ["2H_Crossbow", "Rogue_Cape"], 3200,
		{"run": ["Running_A", "2H_Ranged_Aiming"], "idle": ["Idle", ""], "cheer": ["Cheer", ""]})
	await _bake("knight", adv + "Knight.glb", ["1H_Sword", "Round_Shield", "Knight_Helmet", "Knight_Cape"], 3200,
		{"run": ["Running_A", ""], "idle": ["Idle", ""], "cheer": ["Cheer", ""]})
	await _bake("mage", adv + "Mage.glb", ["2H_Staff", "Mage_Hat", "Mage_Cape"], 3200,
		{"run": ["Running_A", "2H_Melee_Idle"], "idle": ["Idle", ""], "cheer": ["Cheer", ""]})
	await _bake("minion", ske + "Skeleton_Minion.glb", [], 1100,
		{"walk": ["Walking_D_Skeletons", ""], "run": ["Running_C", ""], "death": ["Death_A", ""]})
	await _bake("brute", ske + "Skeleton_Warrior.glb", ["Skeleton_Warrior_Helmet"], 2000,
		{"walk": ["Walking_D_Skeletons", ""], "run": ["Running_C", ""], "death": ["Death_A", ""]})
	var boss := {"idle": ["Idle_Combat", ""], "walk": ["Walking_D_Skeletons", ""], "taunt": ["Taunt", ""],
		"slam": ["2H_Melee_Attack_Chop", ""], "cast": ["Spellcast_Raise", ""], "death": ["Death_A", ""]}
	await _bake("boss_knight", ske + "Skeleton_Warrior.glb", ["Skeleton_Warrior_Helmet"], 6000, boss)
	await _bake("boss_mage", ske + "Skeleton_Mage.glb", ["Skeleton_Mage_Hat"], 6000, boss)
	var dun := _find("KayKit-Dungeon-Remastered", "Assets/gltf/")
	for n in ["chest.glb", "chest_gold.glb", "coin.gltf.glb", "floor_tile_large.gltf.glb", "floor_tile_large_rocks.gltf.glb",
			"floor_dirt_large.gltf.glb", "floor_dirt_large_rocky.gltf.glb", "floor_tile_big_grate.gltf.glb",
			"wall.gltf.glb", "wall_half.gltf.glb", "wall_broken.gltf.glb", "wall_cracked.gltf.glb", "wall_arched.gltf.glb",
			"wall_archedwindow_gated.gltf.glb", "wall_pillar.gltf.glb",
			"pillar.gltf.glb", "pillar_decorated.gltf.glb", "column.gltf.glb", "rubble_half.gltf.glb", "rubble_large.gltf.glb",
			"torch_lit.gltf.glb", "candle_triple.gltf.glb", "banner_green.gltf.glb", "banner_patternA_green.gltf.glb",
			"banner_shield_yellow.gltf.glb", "banner_thin_yellow.gltf.glb", "trunk_medium_A.gltf.glb", "barrier_column.gltf.glb", "crates_stacked.gltf.glb",
			"barrel_large.gltf.glb", "sword_shield_broken.gltf.glb", "coin_stack_large.gltf.glb", "floor_tile_small_weeds_A.gltf.glb"]:
		_prop("d_" + n.get_slice(".", 0), dun + n)
	var hex := _find("KayKit-Medieval-Hexagon", "Assets/gltf/")
	for n in ["tiles/base/hex_grass.gltf", "tiles/base/hex_water.gltf", "decoration/nature/trees_A_medium.gltf",
			"decoration/nature/trees_B_medium.gltf", "decoration/nature/trees_A_large.gltf", "decoration/nature/tree_single_A.gltf",
			"decoration/nature/mountain_A.gltf", "decoration/nature/mountain_B_grass_trees.gltf", "decoration/nature/mountain_C.gltf",
			"decoration/nature/hills_A_trees.gltf", "decoration/nature/rock_single_A.gltf", "decoration/nature/rock_single_C.gltf",
			"decoration/nature/trees_A_cut.gltf", "decoration/nature/tree_single_A_cut.gltf",
			"decoration/props/tent.gltf", "buildings/green/building_church_green.gltf",
			"buildings/neutral/building_destroyed.gltf", "buildings/yellow/building_castle_yellow.gltf",
			"buildings/yellow/building_tower_A_yellow.gltf", "buildings/green/building_home_A_green.gltf",
			"buildings/neutral/fence_stone_straight.gltf", "decoration/nature/cloud_big.gltf", "decoration/nature/cloud_small.gltf",
			"decoration/nature/waterlily_A.gltf", "decoration/nature/waterplant_A.gltf", "decoration/nature/hills_B_trees.gltf",
			"decoration/props/flag_yellow.gltf", "decoration/props/resource_lumber.gltf",
			"buildings/green/building_home_B_green.gltf",
			"buildings/green/building_well_green.gltf", "buildings/neutral/building_grain.gltf"]:
		_prop("h_" + n.get_file().get_slice(".", 0), hex + n)
	_prop("h_windmill", hex + "buildings/green/building_windmill_green.gltf", "", "fan")
	_prop("h_windmill_fan", hex + "buildings/green/building_windmill_green.gltf", "fan")
	var hal := _find("KayKit-Halloween-Bits", "Assets/gltf/")
	for n in ["gravestone", "gravemarker_A", "gravemarker_B", "grave_A", "grave_B", "grave_A_destroyed", "crypt", "shrine_candles",
			"tree_dead_large", "tree_dead_medium", "tree_dead_small", "post_lantern", "post_skull", "fence", "fence_broken", "fence_pillar",
			"ribcage", "skull", "skull_candle", "bone_A", "coffin", "arch", "lantern_standing", "pumpkin_orange_jackolantern",
			"tree_pine_orange_large", "tree_pine_orange_medium", "tree_pine_yellow_large", "tree_pine_yellow_medium",
			"pumpkin_orange", "pumpkin_yellow", "pumpkin_orange_small", "pumpkin_yellow_jackolantern", "fence_gate", "shrine", "arch_gate", "plaque"]:
		_prop("b_" + n, hal + n + ".gltf")
	quit()

func _find(prefix: String, sub: String) -> String:
	for d in DirAccess.get_directories_at(packs):
		if d.begins_with(prefix):
			var a := packs.path_join(d).path_join("addons")
			return a.path_join(DirAccess.get_directories_at(a)[0]).path_join(sub)
	push_error("Missing pack: " + prefix)
	return ""

func _load(path: String) -> Node:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path, st) != OK:
		push_error("Cannot load: " + path)
		return null
	return doc.generate_scene(st)

func _meshes(n: Node, out: Array) -> void:
	if n is MeshInstance3D or n is ImporterMeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_meshes(c, out)

func _mesh_of(n: Node) -> Mesh:
	return n.mesh.get_mesh() if n is ImporterMeshInstance3D else n.mesh

func _rel(n: Node3D, top: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var x: Node = n
	while x != top and x is Node3D:
		t = x.transform * t
		x = x.get_parent()
	return t

## only: bake just the node whose name contains this text, in its own space. skip: leave that node out.
func _prop(id: String, path: String, only := "", skip := "") -> void:
	var s := _load(path)
	if s == null: return
	var list := []
	_meshes(s, list)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for m in list:
		if only != "" and not String(m.name).contains(only): continue
		if skip != "" and String(m.name).contains(skip): continue
		var mesh := _mesh_of(m)
		for i in mesh.get_surface_count():
			st.append_from(mesh, i, Transform3D.IDENTITY if only != "" else _rel(m, s))
	var a := st.commit_to_arrays()
	var clean := []
	clean.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
		clean[k] = a[k]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, clean)
	ResourceSaver.save(out, OUT + id + ".res", ResourceSaver.FLAG_COMPRESS)
	print(id, " ", out.get_aabb().size.snappedf(0.01), " t=", (clean[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3)
	s.free()

func _bake(id: String, path: String, keep: Array, target: int, anims: Dictionary) -> void:
	var s := _load(path)
	root.add_child(s)
	var skel: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = s.find_children("*", "AnimationPlayer", true, false)[0]
	var list := []
	_meshes(s, list)
	var V := PackedVector3Array(); var N := PackedVector3Array(); var UV := PackedVector2Array(); var C := PackedColorArray()
	var B := PackedInt32Array(); var WT := PackedFloat32Array(); var IDX := PackedInt32Array()
	var binds := []  # [skin or null, bone, transform]
	var src := PackedInt32Array()
	for m: MeshInstance3D in list:
		var attached := m.skin == null
		if attached and not (String(m.name) in keep): continue
		var part := binds.size()
		if attached:
			var p := m.get_parent()
			binds.append([null, skel.find_bone(p.bone_name) if p is BoneAttachment3D else 0, m.transform])
		else:
			binds.append([m.skin, -1, Transform3D.IDENTITY])
		for i in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(i)
			var off := V.size()
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var mat := m.mesh.surface_get_material(i)
			var glow := 1.0 if mat and mat.resource_name.begins_with("Glow") else 0.0
			var bs = a[Mesh.ARRAY_BONES]; var ws = a[Mesh.ARRAY_WEIGHTS]; var uv = a[Mesh.ARRAY_TEX_UV]
			var per := 4 if bs == null else int(bs.size() / vs.size())
			for v in vs.size():
				V.append(vs[v]); N.append(a[Mesh.ARRAY_NORMAL][v]); src.append(part)
				UV.append(uv[v] if uv != null else Vector2.ZERO); C.append(Color(glow, 0, 0))
				for k in 4:
					B.append(bs[v * per + k] if bs != null and not attached else 0)
					WT.append(ws[v * per + k] if ws != null and not attached else 0.0)
			for ix in a[Mesh.ARRAY_INDEX]: IDX.append(ix + off)
	# Simplify
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_TEX_UV] = UV; arr[Mesh.ARRAY_INDEX] = IDX
	var full := IDX.size() / 3
	if full > target:
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
		im.generate_lods(60, 25, [])
		for l in im.get_surface_lod_count(0):
			IDX = im.get_surface_lod_indices(0, l)
			if IDX.size() / 3 <= target: break
	# Keep only vertices in use
	var remap := {}; var used := PackedInt32Array(); var I2 := PackedInt32Array()
	for ix in IDX:
		if not remap.has(ix):
			remap[ix] = used.size(); used.append(ix)
		I2.append(remap[ix])
	var nv := used.size()
	var bone_n := skel.get_bone_count()
	var upper := {}
	for b in bone_n:
		var p := b
		while p >= 0:
			if skel.get_bone_name(p) == "chest": upper[b] = true
			p = skel.get_bone_parent(p)
	var frames := []; var meta := {}
	for key in anims:
		var an: String = anims[key][0]; var up: String = anims[key][1]
		var length := ap.get_animation(an).length
		var cnt := maxi(2, roundi(length * FPS))
		meta[key] = Vector2i(frames.size(), cnt)
		for f in cnt:
			var loc := {}
			if up != "":
				ap.play(up); ap.seek(fmod(f / FPS, ap.get_animation(up).length), true)
				for b in upper: loc[b] = skel.get_bone_pose(b)
			ap.play(an); ap.seek(length * f / float(cnt if key != "death" else cnt - 1), true)
			for b in loc: skel.set_bone_pose(b, loc[b])
			var gp := []
			for b in bone_n:
				var pr := skel.get_bone_parent(b)
				var t := skel.get_bone_pose(b)
				gp.append(t if pr < 0 else gp[pr] * t)
			frames.append(gp)
	var h := frames.size()
	var ip := Image.create_empty(nv, h, false, Image.FORMAT_RGBAH)
	var inn := Image.create_empty(nv, h, false, Image.FORMAT_RGB8)
	var aabb := AABB(Vector3.ZERO, Vector3.ONE * 0.1)
	for y in h:
		var gp: Array = frames[y]
		var mats := []
		for bd in binds:
			if bd[0] == null: mats.append([gp[bd[1]] * bd[2]]); continue
			var l := []
			var skin: Skin = bd[0]
			for k in skin.get_bind_count():
				var bi := skin.get_bind_bone(k)
				if bi < 0: bi = skel.find_bone(skin.get_bind_name(k))
				l.append(gp[bi] * skin.get_bind_pose(k))
			mats.append(l)
		for x in nv:
			var o := used[x]
			var part := src[o]
			var p := Vector3.ZERO; var n := Vector3.ZERO
			if binds[part][0] == null:
				p = mats[part][0] * V[o]; n = mats[part][0].basis * N[o]
			else:
				var tw := 0.0
				for k in 4:
					var w := WT[o * 4 + k]
					if w > 0.0:
						var t: Transform3D = mats[part][B[o * 4 + k]]
						p += (t * V[o]) * w; n += (t.basis * N[o]) * w; tw += w
				p /= maxf(tw, 0.0001)
			n = n.normalized()
			aabb = aabb.expand(p)
			ip.set_pixel(x, y, Color(p.x, p.y, p.z, 1.0))
			inn.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	var o2 := []; o2.resize(Mesh.ARRAY_MAX)
	var v2 := PackedVector3Array(); var u2 := PackedVector2Array(); var uu := PackedVector2Array(); var c2 := PackedColorArray(); var n2 := PackedVector3Array()
	for x in nv:
		v2.append(V[used[x]]); n2.append(N[used[x]]); u2.append(UV[used[x]]); uu.append(Vector2(x, 0)); c2.append(C[used[x]])
	o2[Mesh.ARRAY_VERTEX] = v2; o2[Mesh.ARRAY_NORMAL] = n2; o2[Mesh.ARRAY_TEX_UV] = u2; o2[Mesh.ARRAY_TEX_UV2] = uu
	o2[Mesh.ARRAY_COLOR] = c2; o2[Mesh.ARRAY_INDEX] = I2
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o2)
	mesh.custom_aabb = aabb
	mesh.set_meta("pos", ImageTexture.create_from_image(ip))
	mesh.set_meta("nrm", ImageTexture.create_from_image(inn))
	mesh.set_meta("anims", meta)
	ResourceSaver.save(mesh, OUT + id + ".res", ResourceSaver.FLAG_COMPRESS)
	print(id, " triangles ", full, " -> ", I2.size() / 3, ", vertices ", nv, ", frames ", h, ", ", aabb.size.snappedf(0.01), " ", meta)
	s.free()
	await process_frame
