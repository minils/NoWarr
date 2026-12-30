extends LevelBuilder
## Chain reaction. The stream is far too tough to be shot, but the pumpkins in it blow it up and set each other off.

const TOUGH := 2.4

## Whoever aims at pumpkins has less time for cages and chests
func might(d: float) -> float:
	return lv.strength * 1.25 * pow(1.0 + d / 100.0, 1.6)

func pumpkin(d: float, x: float, more := {}) -> Dictionary:
	return super(d, x, {"r": 4.6}.merged(more, true))

## Pumpkins from one spot to another, close enough to light each other. More than 4.6 m apart breaks the chain.
func chain(d: float, x: float, n: int, gap := 3.4, x1 := NAN) -> void:
	for k in n: pumpkin(d + k * gap, x if is_nan(x1) else lerpf(x, x1, k / maxf(1.0, n - 1.0)))

func _build() -> void:
	# One shot, one bang: forty enemies within the first seconds
	first_cage(4)
	wheat(33, 0, 5, 8)
	thing("pumpkin", 33.0, 0, 0.8, 2.0, {"walk": WALK, "r": 5.0})
	cage(44, 0, 4)
	coins(48, 0)
	# Act 1: one pumpkin clears one stretch of the stream
	stream([[62, LEFT, 4], [140, LEFT, 5]], TOUGH * 0.7)
	for k in 10: pumpkin(63 + k * 7.8, LEFT)
	convoy(84, RIGHT, 6, 2, 0, 1.0)
	stream([[140, LEFT, 5], [150, RIGHT, 5], [222, RIGHT, 6]], TOUGH * 0.8)
	for k in 9: pumpkin(151 + k * 7.8, RIGHT)
	convoy(168, LEFT, 6, 3, 1, 1.0)
	chest(226, LEFT)
	# Act 2: one sets off the next
	say(222, "One sets off the next!")
	stream([[238, 0, 11], [298, 0, 11]], TOUGH)
	for k in 4: chain(240 + k * 14.5, -3.2 if k % 2 == 0 else 3.2, 5, 2.4, 3.2 if k % 2 == 0 else -3.2)
	recruits(290, 0, 4, 2)
	stream([[306, RIGHT, 7], [396, RIGHT, 8]], TOUGH)
	for k in 5: chain(308 + k * 18.0, RIGHT, 5)
	forge(328, LEFT, 2)
	stream([[396, RIGHT, 8], [408, LEFT, 8], [484, LEFT, 8]], TOUGH)
	for k in 4: chain(410 + k * 18.5, LEFT, 5)
	convoy(420, RIGHT, 6, 4)
	# Act 3: they roll. Now the moment counts, not the spot.
	say(478, "Wait for the right moment!")
	stream([[496, 0, 9], [560, 0, 10]], TOUGH * 0.8)
	for k in 9: pumpkin(498 + k * 7.0, -3.4 if k % 2 == 0 else 3.4, {"vx": 3.4 if k % 2 == 0 else -3.4, "r": 5.0})
	chest(568, LEFT)
	cage(568, RIGHT, 6, 1)
	stream([[572, LEFT, 7], [652, LEFT, 7]], TOUGH * 0.8)
	for k in 11: pumpkin(574 + k * 7.0, 0, {"vx": 3.2 if k % 2 == 0 else -3.2, "r": 5.0})
	forge(592, RIGHT, 2, 1.4)
	# Act 4: the giant field
	say(664, "Light the whole field!")
	recruits(660, 0, 4)
	stream([[676, 0, FULL], [806, 0, FULL]], TOUGH * 1.2)
	for k in 8: chain(678 + k * 15.6, -3.4 if k % 2 == 0 else 3.4, 5, 2.6, 3.4 if k % 2 == 0 else -3.4)
	thing("pumpkin", 806, 0, 1.6, might(800) * 0.4, {"walk": WALK, "r": 8.0})
	decor("gate", 828)
	coins(806, -2.0, 12, 0.35)
	recruits(814, 0, 3)
