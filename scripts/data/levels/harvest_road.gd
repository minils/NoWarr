extends LevelBuilder
## Escort. The harvest wagon rolls ahead of the squad on a lane of its own and loses cargo with every hit.
## The stream swings over the wagon's lane, and the rewards lie on the other side.

func _build() -> void:
	lane(0, LEFT)
	first_cage(4)
	wheat(33, 0, 4, 8)
	cage(44, 0, 3)
	coins(48, 0)
	# Act 1: whatever walks on the wagon's lane hits the wagon
	stream([[64, LEFT, 4], [150, LEFT, 5]], 0.59)
	convoy(96, RIGHT, 6, 2)
	lane(146, RIGHT)
	stream([[150, LEFT, 5], [160, RIGHT, 5], [226, RIGHT, 6]], 0.59)
	cage(166, LEFT, 4, 1); recruits(180, LEFT, 3)
	chest(204, LEFT)
	# Act 2: roadblocks, and gifts on the other side
	say(196, "Clear the road for the wagon!")
	thing("barricade", 232, RIGHT, 1.5, might(232) * 0.9)
	stream([[236, RIGHT, 6], [318, RIGHT, 6]], 0.59)
	forge(262, LEFT, 2)
	thing("barricade", 296, RIGHT, 1.5, might(296) * 0.9)
	lane(306, LEFT)
	stream([[318, RIGHT, 6], [330, LEFT, 6], [392, LEFT, 7]], 0.65)
	pen(336, RIGHT, 6)
	bell(352, 0.2)
	thing("barricade", 372, LEFT, 1.5, might(372) * 0.9)
	chest(376, RIGHT)
	lane(384, 0)
	stream([[392, LEFT, 7], [404, 0, 10], [424, 0, 10]], 0.91)
	# Act 3: a wheel breaks
	halt(440, [
		["A wheel is broken!", [[0.0, func(): convoy(22, 3.2, 6, 3, 1); stream([[42, LEFT, 6], [92, LEFT, 7], [98, 0, 7], [140, 0, 8]], 0.72)]]],
		["Hold on!", [[0.0, func(): chest(15, -3.3); stream([[44, 0, 9], [96, 0, 11]], 0.98)]]],
	], 4.6, true)
	say(446, "Rolling again!")
	lane(448, RIGHT)
	stream([[480, RIGHT, 7], [560, RIGHT, 7]], 0.72)
	convoy(506, LEFT, 6, 4)
	thing("barricade", 540, RIGHT, 1.5, might(540) * 0.9)
	lane(552, LEFT)
	stream([[560, RIGHT, 7], [572, LEFT, 8], [650, LEFT, 8]], 0.78)
	for k in 3: pumpkin(590 + k * 14, LEFT)
	forge(598, RIGHT, 2)
	thing("barricade", 636, LEFT, 1.5, might(636) * 0.9)
	pen(660, RIGHT, 8, 1)
	lane(650, 0)
	stream([[650, LEFT, 8], [662, 0, 9], [684, 0, 9]], 0.91)
	# Act 4: last storm in front of the village gate
	decor("gate", 760)
	halt(706, [
		["The gate is in sight!", [[0.0, func(): forge(20, -3.2, 2, 1.6); bell(13, 3.3, {"again": 9.0, "camp": true}); stream([[42, RIGHT, 7], [80, RIGHT, 8], [88, LEFT, 8], [126, LEFT, 8]], 0.78)]]],
		["The last storm!", [[0.0, func(): cage(16, -3.4, 8, 2); stream([[44, 0, 10], [70, 0, FULL], [150, 0, FULL]], 1.17)]]],
	])
	coins(745, 0, 10)
	recruits(748, 0, 3)
