extends SceneTree
## godot --headless --path . -s tests/run_tests.gd
## The bot playing all levels takes longest. "-- rules" runs everything else, "-- levels" only the bot.
## "-- content" only looks at what the levels contain. This and "-- levels" also run inside an exported game, see tools/build.sh.
var fails := 0
var checks := 0

func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		printerr("FAIL: ", what)

func empty_level() -> LevelData:
	var l := LevelData.new()
	l.builder = LevelBuilder; l.distance = 400.0
	l.boss_name = "Test"; l.boss_hp = 5
	return l

func sim(up := {}) -> BattleSim:
	var s := BattleSim.new(empty_level(), up)
	s.reliefs = 0                  # no reinforcements, unless a test is about them
	return s

func run(s: BattleSim, seconds: float) -> void:
	for i in int(seconds * 30): s.step()

func _initialize() -> void:
	var part := OS.get_cmdline_user_args()
	if part.is_empty() or "rules" in part:
		_units()
		_things()
		_rules()
		_save()
		_tilt()
		_translations()
	_content()
	if part.is_empty() or "levels" in part: _levels()
	print("%d checks, %d failures" % [checks, fails])
	quit(1 if fails else 0)

func _units() -> void:
	var s := sim()
	ok(s.total() == 1, "Start with one warrior")
	s.recruits.append({"id": 1, "x": 0.0, "z": -3.0, "cls": 0, "n": 1, "pen": 0, "free": false})
	run(s, 1.0)
	ok(s.total() == 2 and s.recruits.is_empty(), "+1 adds a warrior")
	s = sim(); s.recruits.append({"id": 1, "x": 4.0, "z": -3.0, "cls": 0, "n": 1, "pen": 0, "free": false}); s.target_x = -4.0
	run(s, 1.0)
	ok(s.total() == 1, "Recruit on the other side does not count")
	# More warriors = more shots
	var a := sim(); var b := sim(); b.gain(0, 9)
	var na := 0; var nb := 0
	for i in 90:
		a.step(); b.step()
	for e in a.events: na += int(e[0] == "shot")
	var da := 0.0; var db := 0.0
	for i in a.bn: da += a.bdmg[i]
	for i in b.bn: db += b.bdmg[i]
	ok(na > 0 and db > da * 6.0, "More warriors shoot more (%.0f vs %.0f)" % [da, db])
	# Enemies die from shots
	s = sim(); s.add_enemy(0, -20, 0); run(s, 2.0)
	ok(s.en == 0 and s.kills == 1 and s.total() == 1, "Enemy is shot")
	s = sim(); s.count = [0, 0, 0]; s.mul_damage = 5.0; s._shoot(0.0, -1.0, 0.0, 5.0, 0, 0)
	for k in 7: s.add_enemy(0.0, -12.0 - k * 1.2, 0)
	s.count = [1, 0, 0]; s.acc[0] = -99.0; run(s, 0.7)
	ok(s.kills == 5, "A strong shot goes on until its force is spent (%d)" % s.kills)
	# Enemies keep to the stream until they are close, then they run straight at the squad, wherever it is
	s = sim(); s.sx = -4.0; s.target_x = -4.0; s.level.reach = 0.0
	for ty in 3: s.add_enemy(3.0, -40.0 - ty, ty)
	run(s, 1.2)
	var kept := s.en == 3
	for i in s.en: kept = kept and is_equal_approx(s.ex[i], 3.0)
	ok(kept, "From afar enemies keep to the stream")
	s.gain(0, 9); s.events.clear(); run(s, 4.0)
	ok(s.en == 0 and s.slipped == 3 and s.total() < 9 and not s.events.any(func(e): return e[0] == "leak"), "Close by they run at the squad, and nobody gets past it (%d left)" % s.total())
	s = sim(); s.gain(0, 9); s.level.reach = 0.0; s.halt = {"waves": [], "push": 0.0, "wave": 0, "t": 0.0, "list": [{"at": INF}]}
	s.scroll = 0.0; s.add_enemy(3.0, -14.0, 1); run(s, 6.0)
	ok(s.en == 1 and s.ez[0] < -s.STAND + 1.0 and s.total() < 10 and s.total() > 4, "Heavy ones stop in front of a squad that stands still, and throw (%.1f m, %d left)" % [s.ez[0], s.total()])
	s = sim(); s.level.boss_hp = 1e9; s.gain(0, 30); s.travelled = s.length; s.target_x = 3.5; run(s, 8.0)
	ok(s.state == BattleSim.State.BOSS and s.boss.x == 0.0, "Boss keeps its lane")
	s = sim(); s.gain(0, 99); s.sx = -4.0; s.target_x = -4.0; s.level.reach = 0.0
	for k in 60: s.add_enemy(4.0, -1.0 - k * 0.1, 0)
	run(s, 1.5)
	ok(s.en == 0 and s.total() > 80 and s.total() < 97, "A stream that breaks through takes only a share of the squad (%d left)" % s.total())
	# Contact costs warriors
	s = sim(); s.gain(0, 4); s.add_enemy(0, -0.8, 0); s.step()
	ok(s.total() == 4 and s.en == 0, "Contact costs one warrior")
	# A knight absorbs three hits
	s = sim(); s.gain(1, 1); s.hurt(2)
	ok(s.total() == 2, "Knight survives two hits")
	s.hurt(1)
	ok(s.count[1] == 0 and s.count[0] == 1, "Knight falls on the third hit")
	s.hurt(1)
	ok(s.state == BattleSim.State.LOST, "Lost without warriors")
	s = sim(); s.gain(0, 99); s.gain(1, 10); s.gain(2, 10)
	ok(s.slot_cls.size() == s.MAX_SHOWN and s.slot_cls.count(1) >= 7 and s.slot_cls.count(2) >= 7, "Large squads show every class")
	# Mages hit an area
	s = sim(); s.count = [0, 0, 1]; s._reform()
	for x in [-0.8, 0.0, 0.8]: s.add_enemy(x, -8, 0)
	s._build_grid(); s._burst(0, -8, 5.0); s._move_bullets()
	ok(s.en == 0, "Mage hits several enemies")
	# Weapons
	var last := 0.0
	for k in 12:
		s = sim(); s.gain(0, 9); s.weapon = k
		ok(s.dps() > last * 1.03, "Weapon %d is better than the one before" % k)
		last = s.dps()
	# Chest
	s = sim(); thing(s, "chest", 0.0, -20.0, 3.0); run(s, 3.0)
	ok(s.weapon == 1 and s.things.is_empty() and s.total() == 1, "Chest grants a weapon")
	s = sim(); s.gain(0, 39); thing(s, "chest", 0.0, -3.0, 9999.0, {"might": 1.0}); run(s, 1.0)
	ok(s.weapon == 0 and s.total() == 38, "Unopened chest costs warriors")
	s = sim(); thing(s, "gold", 0.0, -20.0, 3.0, {"n": 8}); run(s, 3.0)
	ok(s.coins == 8.0, "Gold grants coins")
	# Wall
	s = sim(); s.walls.append({"id": 1, "x0": -0.5, "x1": 0.5, "z": 2.0, "len": 20.0}); s.target_x = 0.0; s.sx = 0.2; run(s, 0.3)
	ok(absf(s.sx) >= 0.89, "Wall pushes the squad aside")
	s = sim(); s.sx = 0.0; s.walls.append({"id": 1, "x0": -0.5, "x1": 0.5, "z": -8.0, "len": 2.0}); s.add_enemy(0, -30, 0)
	for i in 20: s.step()
	ok(s.ehp[0] == s.E_HP[0], "Wall stops projectiles")
	# Boss
	s = sim(); s.travelled = s.length; run(s, 9.0)
	ok(s.state == BattleSim.State.WON and s.coins >= s.level.reward, "Defeating the boss grants victory and coins")
	s = sim(); s.level.boss_name = ""; s.travelled = s.length; run(s, 0.2)
	ok(s.state == BattleSim.State.WON and s.boss.is_empty(), "Without a boss, the end of the track is the victory")
	s = sim(); s.level.boss_hp = 1e9; s.gain(0, 30); s.travelled = s.length; run(s, 90.0)
	ok(s.state == BattleSim.State.LOST, "An undefeated boss overruns the squad")
	s = sim(); s.gain(0, 19); s.hazards.append({"id": 1, "kind": 0, "x": 0.0, "z": 0.0, "r": 1.5, "t": 0.1, "max": 1.0}); run(s, 0.3)
	ok(s.total() < 20, "Hex circle hits")
	s = sim(); s.gain(0, 3); s.sx = -3.5; s.target_x = -3.5; s.hazards.append({"id": 1, "kind": 0, "x": 3.0, "z": 0.0, "r": 1.5, "t": 0.1, "max": 1.0}); run(s, 0.3)
	ok(s.total() == 4, "Dodging helps")
	ok(sim({"start": 3}).total() == 4, "Starting warriors upgrade")

func thing(s: BattleSim, kind: String, x: float, z: float, hp: float, more := {}) -> Dictionary:
	var t := {"id": s.uid(), "kind": kind, "x": x, "z": z, "w": 1.0, "hp": hp, "max": hp, "flash": 0.0, "wait": 0.5}.merged(more)
	s.things.append(t)
	return t

func _things() -> void:
	var g := sim(); g.level.grace = 50.0; g.gain(0, 4); g.hurt(20)
	ok(g.total() == 3, "Nobody loses in the first seconds")
	g.halt = {"waves": [], "push": 0.0, "wave": 0, "t": 0.0, "list": []}; g.hurt(1); ok(g.total() == 2, "but a halt ends that")
	g.travelled = 60.0; g.hurt(20)
	ok(g.state == BattleSim.State.LOST, "Afterwards losses count")
	# The opening of every level is a success even without steering
	for k in range(1, 11):
		var o := BattleSim.new(load("res://levels/level_%02d.tres" % k)); run(o, 6.8)
		ok(o.total() >= 9 and o.kills >= 25, "Level %d starts with a success (%d warriors, %d kills)" % [k, o.total(), o.kills])
	var s := sim(); thing(s, "cage", 0.0, -14.0, 3.0, {"cls": 1, "n": 2}); run(s, 4.0)
	ok(s.count[1] == 2 and s.things.is_empty(), "Opened cage frees its warriors")
	s = sim(); thing(s, "cage", 0.0, -5.0, 999.0, {"cls": 1, "n": 2}); run(s, 3.0)
	ok(s.total() == 1, "Closed cage frees nobody")
	# The longer a prison wagon is under fire, the more it gives
	s = sim(); s.gain(0, 9); var wagon := thing(s, "convoy", 0.0, -30.0, 200.0, {"cells": 6, "left": 6, "n": 3, "cls": 0, "gift": "warriors", "pace": s.PACE})
	run(s, 2.5); var left: int = wagon.left
	run(s, 1.5)
	ok(left in [4, 5] and wagon.left < left and wagon.left > 0 and s.total() >= 13, "A prison wagon pays cell by cell (%d, then %d left)" % [left, wagon.left])
	run(s, 8.0); ok(s.total() == 28 and s.things.is_empty(), "until it is empty (%d)" % s.total())
	# Carts are hauled away, so the squad catches up slowly
	s = sim(); s.sx = -4.0; s.target_x = -4.0; wagon = thing(s, "cage", 3.0, -20.0, 200.0, {"n": 3, "cls": 0, "pace": s.PACE}); run(s, 2.0)
	ok(absf(wagon.z + 20.0 - 2.0 * s.PACE) < 0.1, "Carts stay in view for long")
	# The arch of the called
	s = sim(); s.gain(0, 9); var arch := thing(s, "arch", 0.0, -24.0, 1.0, {"count": -3, "cls": 0, "cost": 14.0, "pace": s.PACE}); run(s, 1.0)
	var before: int = arch.count; run(s, 2.0)
	ok(before < 0 and arch.count > 0, "First the dead in the arch fall, then warriors appear (%d, then %d)" % [before, arch.count])
	var full: int = arch.count; run(s, 1.0); ok(arch.count > full, "and more and more of them"); run(s, 3.0)
	ok(s.things.is_empty() and s.total() > 10 + full, "Whoever stands in it joins (%d)" % s.total())
	s = sim(); s.gain(0, 9); thing(s, "arch", 0.0, -3.0, 1.0, {"count": -3, "cls": 0, "cost": 999.0}); run(s, 1.0)
	ok(s.total() == 7, "An arch held by the dead costs warriors")
	# The great prison
	s = sim(); s.gain(0, 9); s.level.reach = 30.0; var prison := thing(s, "vault", 0.0, -30.0, 300.0, {"w": 2.3, "cells": 6, "left": 6, "n": 4, "cls": 0, "gift": "warriors", "pace": 9.0, "stop": -15.0})
	for x in [-4.0, 4.0]: s.add_enemy(x, -40.0, 1, 999.0)
	s.halt = {"waves": [], "push": -1.5, "wave": 0, "t": 0.0, "list": []}; run(s, 4.0)
	ok(prison.z == -15.0 and prison.left in [1, 2, 3, 4, 5], "The great prison stops in front of the squad and pays floor by floor (%d left)" % prison.left)
	run(s, 14.0); ok(s.things.is_empty() and s.en == 0 and s.halt.is_empty() and s.total() >= 30, "Its end is the end of the guards and of the halt (%d)" % s.total())
	s = sim(); s.gain(0, 9); thing(s, "convoy", 0.0, -20.0, 60.0, {"cells": 2, "left": 2, "n": 0, "cls": 0, "gift": "weapon"}); run(s, 4.0)
	ok(s.weapon == 2, "A wagon with weapons gives one after another")
	s = sim(); s.gain(0, 9); thing(s, "rune", 0.0, -20.0, 5.0, {"n": 1}); run(s, 5.0)
	ok(s.total() == 16, "Fully charged rune stone brings warriors")
	s = sim(); s.gain(0, 9); thing(s, "rune", 0.0, -3.0, 999.0, {"n": 1}); run(s, 1.0)
	ok(s.total() == 8, "Uncharged rune stone costs warriors")
	s = sim(); thing(s, "rune", 0.0, -2.0, 999.0, {"n": 1}); run(s, 1.0)
	ok(s.total() == 1 and s.state == BattleSim.State.RUN, "A rune stone never takes the last warrior")
	s = sim(); thing(s, "fence", 0.0, -14.0, 3.0, {"pen": 5})
	for x in [-1.0, 0.0, 1.0]: s.recruits.append({"id": s.uid(), "x": x, "z": -16.0, "cls": 0, "n": 1, "pen": 5, "free": false})
	run(s, 4.0)
	ok(s.total() == 4 and s.recruits.is_empty(), "Broken fence frees everyone behind it")
	s = sim(); s.sx = 4.0; s.target_x = 4.0; s.recruits.append({"id": 1, "x": 4.0, "z": -3.0, "cls": 0, "n": 1, "pen": 5, "free": false}); run(s, 1.0)
	ok(s.total() == 1, "Penned recruits cannot be collected")
	s = sim(); thing(s, "pumpkin", 0.0, -20.0, 1.0); thing(s, "pumpkin", 2.5, -20.0, 1.0)
	for x in [-2.0, 2.0, 4.5]: s.add_enemy(x, -20.0, 0)
	run(s, 1.6)
	ok(s.en == 0 and s.things.is_empty(), "Pumpkins blow up enemies and each other")
	s = sim(); thing(s, "bell", 0.0, -8.0, 1.0); s.add_enemy(3.0, -10.0, 1); run(s, 0.6)
	ok(s.things.is_empty() and s.ez[0] < -12.0, "Bell throws enemies back")
	s = sim(); s.sx = -4.0; s.target_x = -4.0; var p := thing(s, "portal", 3.0, -30.0, 9.0, {"every": 0.5}); run(s, 2.0)
	ok(s.en >= 3, "Portal lets enemies through")
	p.hp = 0.0; s.step(); var n := s.en; run(s, 0.8)
	ok(s.things.is_empty() and s.en == n, "Closed portal is silent")
	s = sim(); s.gain(0, 19); thing(s, "crystal", 0.0, -6.0, 1.0); run(s, 0.7)
	var fan := 0
	for i in s.bn: fan += int(s.bvx[i] != 0.0)
	ok(fan > 5, "Crystal splits shots")
	s = sim(); thing(s, "altar", 0.0, -14.0, 3.0, {"pair": 1, "gift": "weapon"}); thing(s, "altar", 4.0, -14.0, 3.0, {"pair": 1, "gift": "warriors", "cls": 0, "n": 3}); run(s, 3.0)
	ok(s.weapon == 1 and s.total() == 1 and s.things.is_empty(), "Only one of two altars gives its gift")
	for k in range(1, 11): ok((load("res://levels/level_%02d.tres" % k).boss_name != "") == (k == 10), "Only level 10 has a boss (%d)" % k)
	s = sim(); ok(s.aid(1000.0) < 0.5 and s.aid(1.0) == 1.0, "Only a weak squad gets help")
	ok(is_equal_approx(s._pressure(1.0), 1.0) == false and s._pressure(1000.0) == 1.0, "Only a strong squad gets a tougher stream")

## Every level is a stream with a lot to shoot open next to it. Also runs in the exported game, which once lacked half of this.
func _content() -> void:
	for k in range(1, 11):
		var lv: LevelData = load("res://levels/level_%02d.tres" % k)
		var foes := 0; var kinds := {}; var arms := 0; var gap := 0.0; var at := 60.0
		for e in lv.build_events():
			if e.t == "enemy": gap = maxf(gap, e.d - at); at = maxf(at, e.d)
			for w in e.get("waves", [{"list": [e]}]):
				for x in w.list:
					foes += int(x.t == "enemy")
					if x.t != "thing": continue
					kinds[x.kind] = kinds.get(x.kind, 0) + 1
					if x.kind == "chest" or x.get("gift", "") == "weapon": arms += maxi(1, x.get("cells", 1))
		ok(lv.rule != LevelData.Rule.NONE or lv.track.size() >= 28, "Level %d has its rows of targets (%d)" % [k, lv.track.size()])
		ok(foes > 1200 and foes < 4500, "Level %d is a stream (%d enemies)" % [k, foes])
		ok(gap < 55.0 or lv.rule in [LevelData.Rule.SIEGE, LevelData.Rule.CROSSING], "without long pauses (%.0f m)" % gap)
		ok(kinds.get("arch", 0) >= 5 and kinds.get("cage", 0) >= 8 and kinds.get("convoy", 0) >= 3 and arms >= 4, "with plenty to shoot at: %s, %d weapons" % [kinds, arms])
		ok(kinds.get("vault", 0) == int(k < 10), "and a great prison at its end")

## Rules of single levels: chain reactions, halts, wagon, banners, ice, avalanche, stars
func ruled(rule: LevelData.Rule) -> BattleSim:
	var l := empty_level()
	l.rule = rule; l.boss_name = ""
	return BattleSim.new(l)

func _rules() -> void:
	var s := ruled(LevelData.Rule.CHAIN); s.sx = -4.0; s.target_x = -4.0; s.level.reach = 0.0
	var p := thing(s, "pumpkin", 0.0, -20.0, 1.0); thing(s, "pumpkin", 2.4, -20.0, 1.0); var far := thing(s, "pumpkin", 2.4, -29.0, 1.0)
	s.add_enemy(3.6, -20.0, 0); p.hp = 0.0; s.step()
	ok(s.things.size() == 2 and s.en == 1, "A chain takes a moment from pumpkin to pumpkin")
	run(s, 0.5)
	ok(s.en == 0 and s.things == [far] and s.blasted == 1 and s.score() == 1.0, "A chain runs to the end and stops at a gap")
	s = ruled(LevelData.Rule.CHAIN); p = thing(s, "pumpkin", 3.5, -30.0, 9.0, {"vx": 3.0}); run(s, 1.0)
	ok(p.vx < 0.0 and p.x < 3.9, "Rolling pumpkins turn at the edge")
	# Halt
	s = ruled(LevelData.Rule.NONE); s.gain(0, 9)
	var foe := {"t": "enemy", "x": 0.0, "ty": 0, "hp": 1.0, "at": 0.5, "z": -15.0}
	s._marks = [{"t": "halt", "d": 5.0, "push": 2.0, "waves": [{"say": "", "list": [foe]}, {"say": "", "list": [foe]}]}]
	run(s, 1.4)
	ok(not s.halt.is_empty() and s.scroll == 0.0 and s.travelled < 8.0, "The squad stops for a halt")
	run(s, 5.0)
	ok(s.halt.is_empty() and s.kills == 2 and s.scroll > 4.0, "It moves on after the last wave (%d kills)" % s.kills)
	# Wagon
	s = ruled(LevelData.Rule.ESCORT); s.sx = -4.0; s.target_x = -4.0; s.gain(0, 3)
	s.add_enemy(0.0, -12.0, 0); run(s, 1.5)
	ok(s.wagon.cargo == s.CARGO - 1 and s.en == 0 and s.total() == 4, "The wagon loses cargo, not the squad")
	thing(s, "barricade", 0.0, -9.0, 999.0); run(s, 1.0)
	ok(s.wagon.cargo == s.CARGO - 4 and s.things.is_empty(), "A roadblock costs cargo")
	s._marks = [{"t": "lane", "d": 0.0, "x": 2.6}]; run(s, 2.0)
	ok(s.wagon.x == 2.6, "The wagon changes lanes")
	# Banners
	s = ruled(LevelData.Rule.SIEGE); s.sx = -4.0; s.target_x = -4.0; s.gain(0, 9); s.level.reach = 0.0
	for x: float in [-3.0, 3.0]: s.banners.append({"id": s.uid(), "x": x, "z": 3.0, "hp": s.BANNER, "flash": 0.0})
	s.add_enemy(3.0, -3.0, 0); run(s, 1.5)
	ok(s.banners[1].hp == s.BANNER and s.total() == 9, "Banners are safe while the squad is still marching")
	s.halt = {"waves": [], "push": 0.0, "wave": 0, "t": 0.0, "list": [], "stuck": false}
	for k in s.BANNER: s.add_enemy(3.0, -3.0 - k * 2.0, 0)
	run(s, 8.0)
	ok(s.banners[0].hp == s.BANNER and s.banners[1].hp == 0 and s.score() == 0.5, "Whoever slips past tears down the closest banner")
	# Crossing: an endless line of prisoners
	s = ruled(LevelData.Rule.CROSSING); s.gain(0, 19); s.level.quota = 4; s.sx = 2.7; s.target_x = 2.7
	s.halt = {"waves": [], "push": 0.0, "wave": 0, "t": 0.0, "list": [{"at": INF}]}
	s.lines.append({"id": s.uid(), "x": 2.7, "n": 1, "secs": 0.3, "made": 0, "age": 0.0}); run(s, 3.0)
	ok(s.things.size() == 11 and s.things.all(func(t): return t.z < -7.0), "Prisoners' carts queue up in front of the squad")
	run(s, 6.0); ok(s.rescued >= 3 and s.things.size() == 11 and s.score() > 0.7, "Whoever is freed is replaced (%d freed)" % s.rescued)
	# Ice and avalanche
	s = ruled(LevelData.Rule.FLIGHT); s.level.reach = 0.0; s.gain(0, 9)
	var wall := thing(s, "ice", -2.3, -6.0, 999.0, {"wall": 1, "n": 0, "w": 2.3}); var thick := thing(s, "ice", 2.3, -6.0, 999.0, {"wall": 1, "n": 3, "cls": 1, "w": 2.3})
	s.add_enemy(3.0, -14.0, 0); run(s, 2.5)
	ok(s.scroll == 0.0 and s.things.size() == 2 and s.ez[0] < wall.z, "Ice stops the squad and the horde")
	var lead := s.chase; run(s, 1.0)
	ok(s.chase < lead, "Meanwhile the avalanche gains ground")
	thick.hp = 0.0; run(s, 1.5)
	ok(s.things.is_empty() and s.count[1] == 3 and s.scroll > 4.0, "One gap opens the wall and frees the frozen warriors")
	lead = s.chase; run(s, 1.0); ok(s.chase > lead, "Running gains distance")
	s.count = [20, 0, 0]; var n := s.total(); s.chase = 0.01; thing(s, "ice", 0.0, -3.0, 999.0, {"wall": 2, "n": 0, "w": 4.6}); run(s, 0.2)
	ok(s.bites == 1 and s.total() < n and s.total() > 3, "The avalanche costs warriors")
	# Rescue
	s = ruled(LevelData.Rule.NONE); s.gain(0, 5); s.hurt(4); run(s, 2.0)
	ok(s.relief >= 0.0 and s.total() > 4, "Reinforcements come")
	s.hurt(99); ok(s.total() == 1, "and have time to arrive")
	run(s, 2.0); s.hurt(99); ok(s.state == BattleSim.State.LOST, "but not twice in a row")
	s = ruled(LevelData.Rule.FLIGHT); s.level.builder = LevelBuilder; s.level.grace = 0.0; s.gain(0, 4); s.hurt(99)
	ok(s.total() == 1 and s.slot_x.size() == 1, "One warrior stays when a single blow would fell the whole squad")
	run(s, 0.5)
	ok(s.state == s.State.RUN and s.total() >= 1, "and the battle goes on")
	# Stars
	s = sim(); s.gain(0, 9); s.travelled = s.length; run(s, 9.0)
	ok(s.stars() == 3, "Everyone alive: three stars"); s.fallen = 6; ok(s.stars() == 1, "Many lost: one star")
	ok(sim().stars() == 0, "No star without a victory")
	# Hand-made levels: goal within reach, everything known
	for k in range(1, 11):
		var lv: LevelData = load("res://levels/level_%02d.tres" % k)
		ok(lv.star_at.x < lv.star_at.y and lv.star_at.y <= 1.0 and lv.goal != "", "Level %d has a goal" % k)

func _save() -> void:
	var S = load("res://scripts/autoload/save_game.gd")
	var g = S.new(); g.path = "user://test_save.json"
	DirAccess.remove_absolute(g.path)
	ok(g.unlocked == 1, "Only level 1 is unlocked")
	g.finish(1, false, 10); ok(g.unlocked == 1 and g.coins == 10, "Defeat unlocks nothing")
	g.finish(1, true, 100); ok(g.unlocked == 2, "Victory unlocks level 2")
	ok(g.finish(1, true, 0, 2) == 2 * g.STAR_COINS and g.finish(1, true, 0, 3) == g.STAR_COINS and g.finish(1, true, 0, 1) == 0 and g.stars[0] == 3, "Every new star is paid once, the best result stays")
	g.coins = 110
	ok(g.buy("damage") and g.coins == 70 and g.up.damage == 1, "Buy an upgrade")
	g.coins = 0; ok(not g.buy("rate"), "No purchase without coins")
	g.coins = 7; g.tilt = true; g.tilt_sens = 5; g.lang = "de"; g.save_game()
	var h = S.new(); h.path = g.path; h.load_game()
	ok(h.unlocked == 2 and h.coins == 7 and h.up.damage == 1 and h.tilt and h.tilt_sens == 5 and h.lang == "de" and h.stars[0] == 3, "Save and load")
	FileAccess.open(g.path, FileAccess.WRITE).store_string('{"unlocked": 5, "coins": 9, "up": {}}')
	var o = S.new(); o.path = g.path; o.load_game(); ok(o.unlocked == 5 and o.stars == ([0, 0, 0, 0, 0, 0, 0, 0, 0, 0] as Array[int]), "Saves from before the stars still work"); o.free()
	FileAccess.open(g.path, FileAccess.WRITE).store_string("broken{")
	var k = S.new(); k.path = g.path; k.load_game(); ok(k.unlocked == 1, "Corrupt save does not crash")
	DirAccess.remove_absolute(g.path)
	g.free(); h.free(); k.free()

func _tilt() -> void:
	var up := Vector3(0, -9.8, 0)
	var right := up.rotated(Vector3(0, 0, 1), deg_to_rad(20))
	ok(Tilt.roll(right) > 19.0, "Right edge down is positive")
	ok(Tilt.to_target(0.8, 3) == 0.0, "Small wobbles are ignored")
	ok(Tilt.to_target(40, 3) == BattleSim.HALF and Tilt.to_target(-40, 3) == -BattleSim.HALF, "Full tilt reaches the edge")
	ok(Tilt.to_target(8, 5) > Tilt.to_target(8, 1), "Sensitivity has an effect")
	var t := Tilt.new()
	ok(is_nan(t.update(Vector3.ZERO, 0.02, 3)), "Swiping stays active without a sensor")
	for i in 30: t.update(right, 0.02, 3)
	ok(absf(t.update(right, 0.02, 3)) < 0.01, "Starting pose is the center")
	for i in 60: t.update(up, 0.02, 3)
	ok(t.update(up, 0.02, 3) < -4.0, "Tilting back steers left")

## Every text shown in the game needs a German translation.
func _translations() -> void:
	var de := TranslationServer.get_translation_object("de")
	var texts := {}
	var S = load("res://scripts/autoload/save_game.gd")
	for id in S.UPGRADES:
		texts[S.UPGRADES[id].name] = 1; texts[S.UPGRADES[id].text] = 1
	for x in BattleSim.WEAPONS + load("res://scripts/ui/ui.gd").CLS_NAME: texts[x] = 1
	for n in range(1, 11):
		var lv: LevelData = load("res://levels/level_%02d.tres" % n)
		texts[lv.title] = 1; if lv.boss_name != "": texts[lv.boss_name] = 1
		texts[lv.hint] = 1; texts[lv.goal] = 1
		for e in lv.build_events():
			if e.t == "say": texts[e.text] = 1
			for w in e.get("waves", []): texts[w.say] = 1
	var re := RegEx.create_from_string("Ui\\.(?:t|label|button)\\(\"((?:[^\"\\\\]|\\\\.)*)\"")
	for dir in ["ui", "view"]:
		for f in DirAccess.get_files_at("res://scripts/" + dir):
			if not f.ends_with(".gd"): continue
			for m in re.search_all(FileAccess.get_file_as_string("res://scripts/%s/%s" % [dir, f])):
				texts[m.get_string(1).c_unescape()] = 1
	for skip in ["", "0", "II", "NoWarr", "%s  %d/%d"]: texts.erase(skip)
	ok(texts.size() > 60, "Texts found (%d)" % texts.size())
	for x in texts: ok(de.get_message(x) != "", "German translation for: " + x)

func play(lv: LevelData, up: Dictionary, use_bot: bool) -> BattleSim:
	var s := BattleSim.new(lv, up)
	while s.state < BattleSim.State.WON and s.time < 400.0:
		if use_bot and int(s.time * 30) % 4 == 0: s.target_x = Bot.steer(s)
		s.events.clear()
		s.step()
	return s

func _levels() -> void:
	# The bot plays through the map from the start and buys upgrades like a player.
	var g = load("res://scripts/autoload/save_game.gd").new(); g.path = "user://test_bot.json"
	for n in range(1, 11):
		var lv: LevelData = load("res://levels/level_%02d.tres" % n)
		var idle := play(lv, g.up, false)
		ok(idle.state == BattleSim.State.LOST, "Level %d cannot be won by standing still" % n)
		var tries := 0
		var s: BattleSim
		var t0 := Time.get_ticks_usec()
		while tries < 10:
			tries += 1
			s = play(lv, g.up, true)
			g.finish(n, s.state == BattleSim.State.WON, int(s.coins))
			for id in ["damage", "rate", "start", "damage", "rate", "damage"]: g.buy(id)
			if s.state == BattleSim.State.WON: break
		ok(s.stars() >= 2, "The bot earns stars in level %d (%d)" % [n, s.stars()])
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		ok(s.state == BattleSim.State.WON, "Level %d is winnable" % n)
		print("Level %2d: tries %d, stars %d, time %.0fs, squad max %d end %d, weapon %d, kills %d, progress %.2f, coins %d, upgrades %s, DPS %.0f, %.2f ms/step" % [
			n, tries, s.stars(), s.time, s.peak, s.total(), s.weapon, s.kills, s.progress(), g.coins, g.up.values(), s.dps(), ms / (s.time * 30.0 * tries)])
	DirAccess.remove_absolute(g.path)
	g.free()
