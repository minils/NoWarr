extends LevelBuilder
## Crossing. The squad holds a fork in the road: on one side an endless line of prisoners' carts, on the other the stream
## with weapons in it. Whoever frees prisoners all the time is overrun, whoever only fights stays weak.

func _build() -> void:
	opening()
	rows(66, [".a.-", "c.x-", "a..>", "..r>"])
	# Act 1: prisoners on the right
	say(134, "Free the prisoners!")
	crossing(150, 1.0, [
		["", [[0.5, func(): rows(34, ["x..<", "...<", "c..<", "...<"], 0.42)]]],
		["The enemy is coming!", [[0.0, func(): rows(26, ["f..<", "...<", "k..<", "x..<"], 0.6)]]],
	])
	rows(176, ["c.a-", "r..>", "..x>", "a.C<", "g.c<", ".A.|", "...="])
	# Act 2: the roads change sides, and more is at stake on both of them
	say(320, "The other way round!")
	crossing(336, -1.0, [
		["", [[0.5, func(): rows(34, ["..x>", "..p>", "..k>", "...>"], 0.5)]]],
		["Hold the crossing!", [[0.0, func(): rows(26, ["..f>", "..C>", "...>", "..x>", "..p>"], 0.68)]]],
	], 2, 0.2)
	rows(362, ["a.c-", "f..>", "..A>", "x.C<", "r.a<", "...="])
	finale(486)
