extends LevelBuilder
## Escort. The harvest wagon rolls ahead of the squad on a lane of its own and loses cargo with every hit.
## The rewards lie on the other side: helping yourself means leaving the wagon alone for a while.

func _build() -> void:
	strength = 7.0; growth = 0.2
	lane(0, LEFT)
	first_cage(3)
	wheat(27, 0, 3, 7)
	cage(35, 0, 2)
	coins(38, 0)
	# Act 1: whatever walks on the wagon's lane hits the wagon
	horde(62, LEFT, 3, 4)
	recruits(66, RIGHT, 2)
	horde(82, LEFT, 3, 5)
	cage(88, RIGHT, 2)
	lane(88, RIGHT)
	horde(106, RIGHT, 4, 4)
	recruits(108, LEFT, 2, 1)
	# Act 2: roadblocks, and gifts on the other side
	say(116, "Clear the road for the wagon!")
	thing("barricade", 136, RIGHT, 1.5, might(136) * 1.3)
	horde(142, LEFT, 3, 5)
	pen(158, LEFT, 4)
	horde(160, RIGHT, 3, 6)
	lane(162, LEFT)
	thing("barricade", 184, LEFT, 1.5, might(184) * 1.4)
	horde(187, LEFT, 4, 5)
	chest(190, RIGHT)
	lane(200, 0)
	horde(212, RIGHT, 3, 6); horde(220, LEFT, 3, 6)
	thing("bell", 214, 0, 0.9, might(214) * 0.4)
	cage(230, RIGHT, 3, 2)
	coins(236, 0)
	# Act 3: a wheel breaks
	halt(250, [
		wave(250, "A wheel is broken!", [[1.0, func(): horde(44, LEFT, 4, 6, 2.6)], [6.0, func(): horde(44, RIGHT, 4, 6, 2.6)]]),
		wave(250, "Hold on!", [[0.0, func(): cage(17, 3.4, 4, 1)], [2.5, func(): horde(44, 0, 5, 7, 2.6)], [8.0, func(): horde(44, LEFT, 4, 6, 2.6); horde(50, RIGHT, 4, 6, 2.6)]]),
	], 2.0, true)
	say(256, "Rolling again!")
	lane(258, RIGHT)
	recruits(276, LEFT, 3)
	horde(286, RIGHT, 5, 9, 2.2)
	thing("barricade", 300, RIGHT, 1.5, might(300) * 1.4)
	lane(306, LEFT)
	thing("pumpkin", 318, LEFT, 0.8, might(318) * 0.3)
	horde(317, LEFT, 6, 10, 2.0)
	pen(322, RIGHT, 5, 1)
	thing("barricade", 340, LEFT, 1.5, might(340) * 1.3)
	horde(348, RIGHT, 5, 9, 2.2)
	chest(356, RIGHT)
	lane(360, 0)
	cage(368, LEFT, 4)
	# Act 4: last storm in front of the village gate
	decor("gate", 418)
	halt(384, [
		wave(384, "The gate is in sight!", [[1.0, func(): horde(42, LEFT, 4, 9, 2.6)], [5.0, func(): horde(42, RIGHT, 4, 9, 2.6)], [9.0, func(): horde(42, 0, 4, 9, 2.6)]]),
		wave(384, "The last storm!", [[0.0, func(): cage(16, -3.4, 4, 2); thing("bell", 12, 3.4, 0.9, might(12) * 0.6, {"camp": true})], [3.0, func(): horde(44, 0, FULL, 14, 3.0)]]),
	], 2.6)
	coins(443, 0, 10)
	recruits(446, 0, 3)
