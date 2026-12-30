extends LevelBuilder
## Siege. The squad marches into the court and holds it. Whoever slips past tears at the banners behind it.
## Carts with prisoners and weapons are driven through the court all the time.

const AT := 118.0

func _build() -> void:
	opening()
	rows(66, [".a.-", "c.x<", "..a<"], 0.45)
	for x: float in [-3.7, 0.0, 3.7]: put("banner", AT - (4.6 if x == 0.0 else 2.0), x)
	decor("gate", AT + 44)
	halt(AT, [
		# Act 1: one lane, and prisoners on the other
		["Hold the court!", [[0.0, func(): rows(22, ["..c<", "..a<", "x.w<", "..c<"], 0.5)]]],
		# Act 2: changing lanes, and a bell for the worst moment
		["The bell throws them back!", [[0.0, func(): bell(12, 0, {"again": 11.0, "camp": true}); rows(26, ["a..>", "f.c>", "..a<", "x.C<", "A..>"], 0.55)]]],
		# A breather: two gifts, one choice
		["Choose a gift!", [[0.0, func(): rows(26, ["l.l|", "c.a|", ".g.|"], 0.5)]]],
		# Act 3: portals inside the court
		["Portals! Close them!", [[0.0, func(): rows(24, ["p.c-", "..p|", "a.x|", "p.k|"], 0.5)]]],
		["", [[0.0, func(): rows(24, ["w.x>", "a.f>", "C..|", "A.a|"], 0.62)]]],
		# Act 4: across the whole width
		["The great storm!", [[0.0, func(): vault(0.0, 10.0, 5)], [0.0, func(): cage(18, -3.6, 8, 2); cage(18, 3.6, 8, 1)],
			[0.5, func(): stream([[44, 0, 9], [80, 0, 11], [190, 0, FULL]], 0.8)]]],
	])
	# The gate stands open, the way through it is the victory lap
	say(AT + 1, "The court is yours!")
	recruits(AT + 61, 0, 3)
	coins(AT + 59, -2.4, 12, 0.35)
