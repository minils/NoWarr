extends SceneTree
## Measures how players of different skill fare: godot --headless --path . -s tools/tune.gd -- <first level> <last level> [runs]
## The first line of a level shows its pace for an average player: targets in view (closer than the horizon and still
## closed), enemies at once, and every 10 s the size of the squad and its firepower as a multiple of LevelData.might().
## Every run prints warriors at the end / largest squad, progress, time, stars and the score they come from. For balancing only, it changes nothing.
## Columns: how many ticks (1/30 s) pass between two decisions, and how far the player misses the wanted spot
const PLAYERS := {"careful": [4, 0.0], "average": [14, 0.8], "clumsy": [24, 1.5], "novice": [34, 2.3]}

const OPEN := ["ice", "crystal", "pumpkin", "barricade"]

func _pace(n: int, level: LevelData, up: Dictionary) -> void:
	var s := BattleSim.new(level, up)
	var k := 0; var seen := 0; var foes := 0; var most := 0; var bare := 0
	var squad := []; var force := []
	while s.state < BattleSim.State.WON and s.time < 400.0:
		if k % 14 == 0: s.target_x = Bot.steer(s) + s.rng.randf_range(-1, 1) * 0.8
		if k % 300 == 0:
			squad.append(s.total())
			force.append(snappedf(s.dps() / level.might(s.travelled + _halted * 7.0), 0.1))
		k += 1
		s.events.clear()
		s.step()
		_halted += 0.0 if s.halt.is_empty() else s.DT
		var c := 0
		for t in s.things: c += int(t.z < 0.0 and not t.kind in OPEN)
		seen += c; bare += int(c < 3); foes += s.en; most = maxi(most, s.en)
	_halted = 0.0
	print("Level %2d  pace      %.1f targets in view, fewer than 3 for %d%% of the time   enemies %d, at most %d   squad %s   force %s" % [n, float(seen) / k, 100 * bare / k, foes / k, most, squad, force])

var _halted := 0.0

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var runs := int(a[2]) if a.size() > 2 else 3
	for n in range(int(a[0]), int(a[1]) + 1):
		var level: LevelData = load("res://levels/level_%02d.tres" % n)
		# Roughly what a player has bought by then
		var up := {"start": n / 4, "damage": n - 1, "rate": n / 2, "coin": 0}
		_pace(n, level, up)
		for who in PLAYERS:
			var wins := 0
			var ends := []
			for r in runs:
				var s := BattleSim.new(level, up)
				s.rng.seed = r
				var k: int = r * 5
				while s.state < BattleSim.State.WON and s.time < 400.0:
					if k % PLAYERS[who][0] == 0: s.target_x = Bot.steer(s) + s.rng.randf_range(-1, 1) * PLAYERS[who][1]
					k += 1
					s.events.clear()
					s.step()
				wins += int(s.state == BattleSim.State.WON)
				ends.append("%d/%d %d%% %ds %d* (%.2f)" % [s.total(), s.peak, s.progress() * 100, s.time, s.stars(), s.score()])
			print("Level %2d  %-8s won %d/%d   %s" % [n, who, wins, runs, "   ".join(ends)])
	quit()
