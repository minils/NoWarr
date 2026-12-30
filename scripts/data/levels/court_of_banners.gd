extends LevelBuilder
## Siege. The squad marches into the court and holds it. Whoever slips past tears at the banners behind it.

const AT := 78.0

func _build() -> void:
	strength = 9.0; growth = 0.35
	first_cage(4)
	wheat(27, 0, 3, 7)
	cage(36, 0, 3)
	coins(39, 0)
	horde(52, LEFT, 4, 4)
	cage(56, RIGHT, 3, 1)
	recruits(66, 0, 3)
	for x: float in [-3.7, 0.0, 3.7]: put("banner", AT - (4.6 if x == 0.0 else 2.0), x)
	decor("gate", AT + 40)
	var gong := func(): thing("bell", 11, 0, 0.9, might(11) * 0.5, {"again": 15.0, "camp": true})
	halt(AT, [
		# Act 1: one lane
		wave(AT, "Hold the court!", [[1.0, func(): horde(42, LEFT, 5, 6, 2.0)], [7.0, func(): horde(42, RIGHT, 5, 8, 2.0)]]),
		# Act 2: changing lanes, and a bell for the worst moment
		wave(AT + 40, "The bell throws them back!", [[0.0, gong], [0.0, func(): cage(17, 3.4, 3)], [1.0, func(): horde(42, RIGHT, 5, 8, 2.0)], [4.0, func(): horde(42, LEFT, 5, 8, 2.0)],
			[7.0, func(): horde(42, RIGHT, 5, 9, 2.0)], [9.5, func(): horde(42, LEFT, 5, 9, 2.0)]]),
		# A breather: two gifts, one choice
		wave(AT + 60, "Choose a gift!", [[0.0, func():
			thing("altar", 15, -2.6, 1.2, might(15) * 1.2, {"pair": 1, "gift": "warriors", "cls": 2, "n": 5, "camp": true})
			thing("altar", 15, 2.6, 1.2, might(15) * 1.2, {"pair": 1, "gift": "weapon", "camp": true})], [6.0, func(): horde(42, 0, 6, 7, 6.0)]]),
		# Act 3: portals inside the court
		wave(AT + 90, "Portals! Close them!", [[0.0, func(): thing("portal", 24, -3.0, 1.1, might(24) * 1.8, {"every": 0.7})],
			[5.0, func(): thing("portal", 28, 3.0, 1.1, might(28) * 2.0, {"every": 0.7}); cage(15, 3.4, 4)],
			[9.0, func(): horde(42, 0, 6, 11, 6.0)]]),
		wave(AT + 120, "", [[0.0, func(): cage(16, -3.4, 4, 1)], [2.0, func(): horde(42, 0, 4, 9, 3.6, 0.25)], [6.0, func(): horde(42, LEFT, 5, 12, 6.0)], [10.0, func(): horde(42, RIGHT, 5, 12, 6.0)],
			[12.0, func(): thing("portal", 26, 0, 1.1, might(26) * 2.2, {"every": 0.6})]]),
		# Act 4: across the whole width
		wave(AT + 170, "The great storm!", [[0.0, func(): cage(15, 3.4, 5, 2)], [4.0, func(): horde(42, 0, FULL, 12, 6.0)], [13.0, func(): horde(42, 0, FULL, 18, 6.5, 0.05)]]),
	], 3.0)
	# The gate stands open, the way through it is the victory lap
	say(AT + 1, "The court is yours!")
	recruits(AT + 61, 0, 3)
	coins(AT + 59, -2.4, 12, 0.35)
