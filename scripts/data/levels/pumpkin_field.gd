extends LevelBuilder
## Chain reaction. The hordes are far too tough to be shot, but pumpkins blow them up and set each other off.
## Only the pumpkins in the front row can be reached, so it matters which one is lit.

const TOUGH := 4.0

func pumpkin(d: float, x: float, more := {}) -> Dictionary:
	return super(d, x, {"r": 3.7}.merged(more, true))

func _build() -> void:
	strength = 7.0; growth = 0.16
	# One shot, one bang: thirty enemies within the first seconds
	first_cage(3)
	wheat(27, 0, 4, 7)
	thing("pumpkin", 26.6, 0, 0.8, 2.0, {"walk": WALK, "r": 4.6})
	cage(36, 0, 2)
	coins(39, 0)
	# Act 1: one pumpkin clears one crowd
	horde(56, LEFT, 5, 5, TOUGH)
	pumpkin(57, LEFT, {"walk": WALK})
	cage(62, RIGHT, 2)
	horde(82, RIGHT, 5, 6, TOUGH)
	pumpkin(83, RIGHT, {"walk": WALK})
	recruits(84, LEFT, 2, 1)
	horde(106, LEFT, 4, 5, TOUGH); pumpkin(106, LEFT, {"walk": WALK})
	horde(114, RIGHT, 4, 5, TOUGH); pumpkin(114, RIGHT, {"walk": WALK})
	chest(124, 0)
	# Act 2: one sets off the next
	say(120, "One sets off the next!")
	horde(146, 0, FULL, 5, TOUGH)
	for k in 4: pumpkin(147, -3.6 + k * 2.4, {"walk": WALK})
	cage(162, LEFT, 3)
	recruits(168, RIGHT, 3, 2)
	# The left one runs back through the whole horde, the right one is a dud
	horde(190, 0, FULL, 9, TOUGH)
	for k in 4: pumpkin(190.5 + k * 1.9, -3.6 + k * 1.9, {"walk": WALK})
	pumpkin(190.5, 3.6, {"walk": WALK, "r": 1.6})
	for k in 2: pumpkin(194.5 + k * 2.4, -3.2 + k * 0.6, {"walk": WALK})
	cage(212, RIGHT, 3, 1)
	coins(208, LEFT)
	# Two long columns, linked at the far end
	horde(232, LEFT, 5, 11, TOUGH); horde(234, RIGHT, 5, 9, TOUGH)
	for k in 5: pumpkin(233 + k * 2.4, LEFT, {"walk": WALK})
	for k in 3: pumpkin(242.6 - k * 2.4, 0.0 if k == 0 else RIGHT, {"walk": WALK})
	pumpkin(233, RIGHT, {"walk": WALK})
	recruits(256, 0, 2, 2)
	# Act 3: they roll. Now the moment counts, not the spot.
	say(262, "Wait for the right moment!")
	horde(286, LEFT, 5, 7, TOUGH)
	pumpkin(287, -1.0, {"walk": WALK, "vx": 2.6})
	cage(300, RIGHT, 3)
	horde(316, 0, 6, 8, TOUGH)
	pumpkin(316, -3.6, {"walk": WALK, "vx": 3.0})
	pumpkin(320, 3.6, {"walk": WALK, "vx": -3.0})
	chest(336, LEFT)
	recruits(336, RIGHT, 2, 1)
	horde(352, RIGHT, 5, 8, TOUGH); horde(362, LEFT, 5, 8, TOUGH)
	pumpkin(353, 0, {"walk": WALK, "vx": 2.6}); pumpkin(364, 0, {"walk": WALK, "vx": -2.6})
	cage(380, 0, 4)
	coins(384, 0, 8)
	# Act 4: the giant field
	say(392, "Light the whole field!")
	horde(424, 0, FULL, 22, TOUGH)
	for row in 7:
		for k in 3: pumpkin(424.5 + row * 2.5, (k - 1) * 2.7 + (0.6 if row % 2 == 1 else -0.6), {"walk": WALK})
	thing("pumpkin", 443.5, 0, 1.6, might(443) * 0.8, {"walk": WALK, "r": 6.0})
	coins(462, -2.0, 12, 0.35)
	recruits(470, 0, 3)
