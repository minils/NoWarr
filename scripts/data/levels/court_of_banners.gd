extends LevelBuilder
## Siege. The squad marches into the court and holds it. Whoever slips past tears at the banners behind it.

const AT := 104.0

func _build() -> void:
	first_cage(4)
	wheat(33, 0, 4, 8)
	cage(44, 0, 4)
	coins(48, 0)
	stream([[64, LEFT, 4], [100, LEFT, 5]], 0.80)
	cage(70, RIGHT, 4, 1)
	recruits(84, RIGHT, 3)
	for x: float in [-3.7, 0.0, 3.7]: put("banner", AT - (4.6 if x == 0.0 else 2.0), x)
	decor("gate", AT + 40)
	halt(AT, [
		# Act 1: one lane, and prisoners to be freed on the other
		["Hold the court!", [[0.0, func(): convoy(24, 3.2, 6, 2, 0, 1.4)], [1.0, func(): stream([[44, LEFT, 5], [130, LEFT, 6]], 0.88)]]],
		# Act 2: changing lanes, and a bell for the worst moment
		["The bell throws them back!", [[0.0, func(): bell(12, 0, {"again": 11.0, "camp": true}); forge(26, -3.2, 2)],
			[1.0, func(): stream([[44, RIGHT, 6], [84, RIGHT, 7], [90, LEFT, 7], [120, LEFT, 7], [126, RIGHT, 7], [160, RIGHT, 7]], 0.97)]]],
		# A breather: two gifts, one choice
		["Choose a gift!", [[0.0, func(): altars(16, 10, 2, {"camp": true})], [4.0, func(): stream([[44, 0, 7], [90, 0, 9]], 0.88)]]],
		# Act 3: portals inside the court
		["Portals! Close them!", [[0.0, func(): portal(26, -3.0)], [6.0, func(): portal(30, 3.0); cage(15, 0, 8, 1)],
			[2.0, func(): stream([[44, 0, 7], [130, 0, 9]], 0.80)]]],
		["", [[0.0, func(): convoy(24, -3.2, 6, 5, 0, 1.3); chest(15, 3.3)], [1.0, func(): stream([[44, RIGHT, 7], [90, RIGHT, 8], [98, 0, 9], [150, 0, 10]], 1.05)]]],
		# Act 4: across the whole width
		["The great storm!", [[0.0, func(): forge(24, 3.2, 2, 1.4); cage(15, -3.4, 10, 2)], [2.0, func(): stream([[44, 0, 9], [80, 0, FULL], [190, 0, FULL]], 1.58)]]],
	])
	# The gate stands open, the way through it is the victory lap
	say(AT + 1, "The court is yours!")
	recruits(AT + 61, 0, 3)
	coins(AT + 59, -2.4, 12, 0.35)
