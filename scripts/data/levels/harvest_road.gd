extends LevelBuilder
## Escort. The harvest wagon rolls ahead of the squad on a lane of its own and loses cargo with every hit.
## The stream swings over the wagon's lane, and most of the targets come on the others.

func _build() -> void:
	lane(0, LEFT)
	opening(4)
	# Act 1: whatever walks on the wagon's lane hits the wagon
	stream([[78, LEFT, 4], [160, LEFT, 5]], 0.42)
	rows(66, ["..a-", "..c-", ".cx-", "..a-"])
	lane(146, RIGHT)
	stream([[160, LEFT, 5], [170, RIGHT, 5], [240, RIGHT, 6]], 0.45)
	rows(152, ["a..-", "c..-", "xc.-", "w..-"])
	# Act 2: roadblocks, and gifts on the other side
	say(212, "Clear the road for the wagon!")
	thing("barricade", 246, RIGHT, 1.5, force(246) * 0.7)
	stream([[250, RIGHT, 6], [318, RIGHT, 6]], 0.45)
	rows(232, ["a..-", "fc.-", "C..-", "a..-"])
	thing("barricade", 300, RIGHT, 1.5, force(300) * 0.7)
	lane(310, LEFT)
	stream([[318, RIGHT, 6], [330, LEFT, 6], [392, LEFT, 7]], 0.48)
	rows(320, ["..x-", ".bA-", "..k-", ".gC-"])
	thing("barricade", 372, LEFT, 1.5, force(372) * 0.7)
	lane(390, 0)
	stream([[392, LEFT, 7], [404, 0, 10], [430, 0, 10]], 0.7)
	rows(402, ["a.x-", "c.a-"])
	# Act 3: a wheel breaks
	halt(440, [
		["A wheel is broken!", [[0.0, func(): rows(26, ["a.c<", "x.w<", "c.a|", "k.f|"], 0.5)]]],
		["Hold on!", [[0.0, func(): rows(26, ["C.a|", "x.A|", "c.g="], 0.62)]]],
	], 4.6, true)
	say(446, "Rolling again!")
	lane(448, RIGHT)
	stream([[480, RIGHT, 7], [566, RIGHT, 7]], 0.5)
	rows(466, ["c..-", "x..-", "A..-", "wc.-", "a..-"])
	thing("barricade", 530, RIGHT, 1.5, force(530) * 0.7)
	lane(566, LEFT)
	stream([[566, RIGHT, 7], [578, LEFT, 8], [650, LEFT, 8]], 0.55)
	for k in 3: pumpkin(590 + k * 14, LEFT)
	rows(576, ["..f-", ".ca-", "..C-", "..A-"])
	thing("barricade", 630, LEFT, 1.5, force(630) * 0.7)
	lane(660, 0)
	# Act 4: last storm in front of the village gate
	decor("gate", 726)
	halt(676, [
		["The gate is in sight!", [[0.0, func(): rows(26, ["a.x>", "c.f>", "A.C<"], 0.55)], [0.0, func(): bell(13, 3.3, {"again": 9.0, "camp": true})]]],
		["The great prison!", [[0.0, func(): vault(0.0, 8.0)], [0.5, func(): stream([[44, 0, 9], [70, 0, 11], [150, 0, FULL]], 0.62)]]],
	])
	coins(690, 0, 12)
