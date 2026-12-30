extends SceneTree
## godot --headless --path . -s tests/run_tests.gd
var fails := 0
var checks := 0

func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		printerr("FEHLER: ", what)

func empty_level() -> LevelData:
	var l := LevelData.new()
	l.slots = 30; l.horde = 0; l.horde_growth = 0; l.recruits = 0; l.chests = 0; l.boss_hp = 5
	return l

func sim(up := {}) -> BattleSim:
	var s := BattleSim.new(empty_level(), up)
	s._queue = []
	return s

func run(s: BattleSim, seconds: float) -> void:
	for i in int(seconds * 30): s.step()

func _initialize() -> void:
	_units()
	_save()
	_tilt()
	_levels()
	print("%d Prüfungen, %d Fehler" % [checks, fails])
	quit(1 if fails else 0)

func _units() -> void:
	var s := sim()
	ok(s.total() == 1, "Start mit einem Krieger")
	s.recruits.append({"id": 1, "x": 0.0, "z": -3.0, "cls": 0, "n": 1})
	run(s, 1.0)
	ok(s.total() == 2 and s.recruits.is_empty(), "+1 gibt einen Krieger")
	s = sim(); s.recruits.append({"id": 1, "x": 4.0, "z": -3.0, "cls": 0, "n": 1}); s.target_x = -4.0
	run(s, 1.0)
	ok(s.total() == 1, "Rekrut auf der anderen Seite zählt nicht")
	# Mehr Krieger = mehr Schüsse
	var a := sim(); var b := sim(); b.gain(0, 9)
	var na := 0; var nb := 0
	for i in 90:
		a.step(); b.step()
	for e in a.events: na += int(e[0] == "shot")
	var da := 0.0; var db := 0.0
	for i in a.bn: da += a.bdmg[i]
	for i in b.bn: db += b.bdmg[i]
	ok(na > 0 and db > da * 6.0, "Mehr Krieger schießen mehr (%.0f zu %.0f)" % [da, db])
	# Gegner sterben durch Beschuss
	s = sim(); s.add_enemy(0, -20, 0); run(s, 2.0)
	ok(s.en == 0 and s.kills == 1 and s.total() == 1, "Gegner wird erschossen")
	# Berührung kostet Krieger
	s = sim(); s.gain(0, 4); s.add_enemy(0, -0.8, 0); s.step()
	ok(s.total() == 4 and s.en == 0, "Berührung kostet einen Krieger")
	# Ritter fängt drei Treffer ab
	s = sim(); s.gain(1, 1); s.hurt(2)
	ok(s.total() == 2, "Ritter hält zwei Treffer aus")
	s.hurt(1)
	ok(s.count[1] == 0 and s.count[0] == 1, "Ritter fällt beim dritten Treffer")
	s.hurt(1)
	ok(s.state == BattleSim.State.LOST, "Ohne Krieger verloren")
	# Magier trifft Fläche
	s = sim(); s.count = [0, 0, 1]; s._reform()
	for x in [-0.8, 0.0, 0.8]: s.add_enemy(x, -8, 0)
	s._burst(0, -8, 5.0); s._move_bullets()
	ok(s.en == 0, "Magier trifft mehrere Gegner")
	# Truhe
	s = sim(); s.chests.append({"id": 1, "x": 0.0, "z": -20.0, "hp": 3.0, "max": 3.0, "flash": 0.0}); run(s, 3.0)
	ok(s.weapon == 1 and s.chests.is_empty() and s.total() == 1, "Truhe gibt Waffe")
	s = sim(); s.gain(0, 9); s.chests.append({"id": 1, "x": 0.0, "z": -3.0, "hp": 9999.0, "max": 9999.0, "flash": 0.0}); run(s, 1.0)
	ok(s.weapon == 0 and s.total() == 7, "Ungeöffnete Truhe kostet Krieger")
	# Mauer
	s = sim(); s.walls.append({"id": 1, "x0": -0.5, "x1": 0.5, "z": 2.0, "len": 20.0}); s.target_x = 0.0; s.sx = 0.2; run(s, 0.3)
	ok(absf(s.sx) >= 0.89, "Mauer schiebt den Trupp zur Seite")
	s = sim(); s.sx = 0.0; s.walls.append({"id": 1, "x0": -0.5, "x1": 0.5, "z": -8.0, "len": 2.0}); s.add_enemy(0, -30, 0)
	for i in 20: s.step()
	ok(s.ehp[0] == s.E_HP[0], "Mauer hält Geschosse auf")
	# Boss
	s = sim(); s.travelled = s.length; run(s, 9.0)
	ok(s.state == BattleSim.State.WON and s.coins >= s.level.reward, "Boss besiegt gibt Sieg und Münzen")
	s = sim(); s.level.boss_hp = 1e9; s.gain(0, 30); s.travelled = s.length; run(s, 90.0)
	ok(s.state == BattleSim.State.LOST, "Unbesiegter Boss überrennt den Trupp")
	s = sim(); s.gain(0, 19); s.hazards.append({"id": 1, "kind": 0, "x": 0.0, "z": 0.0, "r": 1.5, "t": 0.1, "max": 1.0}); run(s, 0.3)
	ok(s.total() < 20, "Bannkreis trifft")
	s = sim(); s.gain(0, 3); s.sx = -3.5; s.target_x = -3.5; s.hazards.append({"id": 1, "kind": 0, "x": 3.0, "z": 0.0, "r": 1.5, "t": 0.1, "max": 1.0}); run(s, 0.3)
	ok(s.total() == 4, "Ausweichen hilft")
	ok(sim({"start": 3}).total() == 4, "Upgrade Startkrieger")

func _save() -> void:
	var S = load("res://scripts/autoload/save_game.gd")
	var g = S.new(); g.path = "user://test_save.json"
	DirAccess.remove_absolute(g.path)
	ok(g.unlocked == 1, "Nur Level 1 frei")
	g.finish(1, false, 10); ok(g.unlocked == 1 and g.coins == 10, "Niederlage schaltet nichts frei")
	g.finish(1, true, 100); ok(g.unlocked == 2, "Sieg schaltet Level 2 frei")
	ok(g.buy("damage") and g.coins == 70 and g.up.damage == 1, "Upgrade kaufen")
	g.coins = 0; ok(not g.buy("rate"), "Ohne Münzen kein Kauf")
	g.coins = 7; g.tilt = true; g.tilt_sens = 5; g.save_game()
	var h = S.new(); h.path = g.path; h.load_game()
	ok(h.unlocked == 2 and h.coins == 7 and h.up.damage == 1 and h.tilt and h.tilt_sens == 5, "Speichern und Laden")
	FileAccess.open(g.path, FileAccess.WRITE).store_string("kaputt{")
	var k = S.new(); k.path = g.path; k.load_game(); ok(k.unlocked == 1, "Kaputter Spielstand stürzt nicht ab")
	DirAccess.remove_absolute(g.path)
	g.free(); h.free(); k.free()

func _tilt() -> void:
	var up := Vector3(0, -9.8, 0)
	var right := up.rotated(Vector3(0, 0, 1), deg_to_rad(20))
	ok(Tilt.roll(right) > 19.0, "Rechte Kante unten ist positiv")
	ok(Tilt.to_target(0.8, 3) == 0.0, "Kleine Wackler werden ignoriert")
	ok(Tilt.to_target(40, 3) == BattleSim.HALF and Tilt.to_target(-40, 3) == -BattleSim.HALF, "Volle Neigung reicht bis zum Rand")
	ok(Tilt.to_target(8, 5) > Tilt.to_target(8, 1), "Empfindlichkeit wirkt")
	var t := Tilt.new()
	ok(is_nan(t.update(Vector3.ZERO, 0.02, 3)), "Ohne Sensor bleibt Wischen aktiv")
	for i in 30: t.update(right, 0.02, 3)
	ok(absf(t.update(right, 0.02, 3)) < 0.01, "Starthaltung ist die Mitte")
	for i in 60: t.update(up, 0.02, 3)
	ok(t.update(up, 0.02, 3) < -4.0, "Zurückkippen lenkt nach links")

func play(lv: LevelData, up: Dictionary, use_bot: bool) -> BattleSim:
	var s := BattleSim.new(lv, up)
	while s.state < BattleSim.State.WON and s.time < 240.0:
		if use_bot and int(s.time * 30) % 4 == 0: s.target_x = Bot.steer(s)
		s.events.clear()
		s.step()
	return s

func _levels() -> void:
	# Der Bot spielt die Karte von vorn durch und kauft wie ein Spieler Upgrades.
	var g = load("res://scripts/autoload/save_game.gd").new(); g.path = "user://test_bot.json"
	for n in range(1, 11):
		var lv: LevelData = load("res://levels/level_%02d.tres" % n)
		var idle := play(lv, g.up, false)
		ok(idle.state == BattleSim.State.LOST, "Level %d nicht durch Stillstehen gewinnbar" % n)
		var tries := 0
		var s: BattleSim
		var t0 := Time.get_ticks_usec()
		while tries < 10:
			tries += 1
			s = play(lv, g.up, true)
			g.finish(n, s.state == BattleSim.State.WON, int(s.coins))
			for id in ["damage", "rate", "start", "damage", "rate", "damage"]: g.buy(id)
			if s.state == BattleSim.State.WON: break
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		ok(s.state == BattleSim.State.WON, "Level %d ist gewinnbar" % n)
		print("Level %2d: Versuche %d, Zeit %.0fs, Trupp max %d Ende %d, Waffe %d, Kills %d, Fortschritt %.2f, Münzen %d, Upgrades %s, DPS %.0f, %.2f ms/Schritt" % [
			n, tries, s.time, s.peak, s.total(), s.weapon, s.kills, s.progress(), g.coins, g.up.values(), s.dps(), ms / (s.time * 30.0 * tries)])
	DirAccess.remove_absolute(g.path)
	g.free()
