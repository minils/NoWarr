extends SceneTree
## Measures how players of different skill fare: godot --headless --path . -s tools/tune.gd -- <first level> <last level> [runs]
## Every run prints warriors at the end / largest squad, progress, time, stars and the score they come from. For balancing only, it changes nothing.
## Columns: how many ticks (1/30 s) pass between two decisions, and how far the player misses the wanted spot
const PLAYERS := {"careful": [4, 0.0], "average": [14, 0.8], "clumsy": [24, 1.5], "novice": [34, 2.3]}

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var runs := int(a[2]) if a.size() > 2 else 3
	for n in range(int(a[0]), int(a[1]) + 1):
		var level: LevelData = load("res://levels/level_%02d.tres" % n)
		# Roughly what a player has bought by then
		var up := {"start": n / 4, "damage": n - 1, "rate": n / 2, "coin": 0}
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
