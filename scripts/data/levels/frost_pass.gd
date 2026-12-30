extends LevelBuilder
## Flight. An avalanche follows the squad and gains ground at every wall of ice.
## The stream piles up behind the walls. Their thin part breaks quickly, the thick one holds frozen warriors.
## Nothing is on wheels here: what the squad does not open in passing is lost to the snow.

## Everything rushes past, so there is less to win than elsewhere
func curve(d: float) -> float:
	return lv.might(d) * 0.45

func field(d: float, list: Array, load := 0.42, gap := 11.0) -> void:
	rows(d, list, load, gap, false)

func _build() -> void:
	opening()
	# Act 1: a thin wall, plenty of time
	say(52, "Break through the ice!")
	field(60, [".a.-"])
	ice(76, [[3.0, 0], [2.2, 0], [3.0, 0]])
	field(88, ["c..>", "a.x>", "..c>", ".a.>"])
	ice(134, [[2.4, 0], [4.0, 5]])
	# Act 2: quick or worthwhile
	say(142, "Frozen warriors!")
	field(146, ["x.a<", "..c<", "k..<", "..w<", ".a.<", "c.g<"])
	ice(214, [[5.0, 6], [3.0, 0], [6.2, 9]])
	field(226, ["a.x>", "c..>", "f.a>", "..C>", "a..>", ".x.>"])
	ice(294, [[3.0, 0], [6.0, 8]], 1)
	field(306, ["..a<", "x.c<", "..A<", ".C.<", "..f<"])
	ice(364, [[6.2, 9], [3.0, 0]], 2)
	# Act 3: the stream gathers behind the ice, a crystal helps with both
	say(372, "They wait behind the ice!")
	field(376, ["a.c|", ".y.|", "C.x|"], 0.55)
	ice(412, [[3.8, 0], [3.2, 0], [5.6, 8]])
	field(424, ["a..>", "x.k>", "w..>", "A.c>", "..g>", "f..>", "a.C>"])
	ice(506, [[5.2, 8], [3.4, 0]])
	field(518, ["y.x|", "A.a|", "c.C|", ".f.|"], 0.55)
	ice(566, [[3.4, 0], [6.4, 10]], 2)
	# Act 4: two walls in a row, then the great prison, and the mountain right behind
	say(574, "Run for it!")
	recruits(578, 0, 4)
	field(588, ["A.x|", ".y.|", "a.C|"], 0.6)
	ice(624, [[3.6, 0], [4.8, 0], [3.6, 0]])
	field(636, ["C.f|", ".A.|", "x.a|"], 0.6)
	ice(672, [[4.6, 0], [3.4, 0], [4.6, 0]])
	halt(690, [["The great prison!", [[0.0, func(): vault(0.0, 7.0)], [0.5, func(): stream([[44, 0, 9], [120, 0, FULL]], 0.6)]]]])
	decor("gate", 730)
	coins(702, 0, 10)
