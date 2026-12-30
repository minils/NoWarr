extends LevelBuilder
## Chain reaction. The stream is far too tough to be shot, but the pumpkins in it blow it up and set each other off.
## Explosions open carts and fill arches as well.

const TOUGH := 1.8

## Whoever aims at pumpkins has less time for everything else
func curve(d: float) -> float:
	return lv.strength * pow(1.0 + d / 35.0, 1.95)

func pumpkin(d: float, x: float, more := {}) -> Dictionary:
	return super(d, x, {"r": 4.6}.merged(more, true))

## Pumpkins from one spot to another, close enough to light each other. More than 4.6 m apart breaks the chain.
func chain(d: float, x: float, n: int, gap := 3.4, x1 := NAN) -> void:
	for k in n: pumpkin(d + k * gap, x if is_nan(x1) else lerpf(x, x1, k / maxf(1.0, n - 1.0)))

func _build() -> void:
	# One shot, one bang: forty enemies within the first seconds
	opening()
	thing("pumpkin", 33.0, 0, 0.8, 2.0, {"walk": WALK, "r": 5.0})
	# Act 1: one pumpkin clears one stretch of the stream
	stream([[70, LEFT, 4], [140, LEFT, 5]], TOUGH * 0.7)
	for k in 9: pumpkin(71 + k * 7.8, LEFT)
	rows(66, [".a.-", "..c-", "..x-", ".ca-", "..C-"])
	stream([[140, LEFT, 5], [150, RIGHT, 5], [236, RIGHT, 6]], TOUGH * 0.8)
	for k in 10: pumpkin(151 + k * 7.8, RIGHT)
	rows(166, ["a..-", "xc.-", "w..-", "a..-"])
	# Act 2: one sets off the next
	say(236, "One sets off the next!")
	stream([[250, 0, 11], [310, 0, 11]], TOUGH)
	for k in 4: chain(252 + k * 14.5, -3.2 if k % 2 == 0 else 3.2, 5, 2.4, 3.2 if k % 2 == 0 else -3.2)
	rows(246, ["C.a-", ".x.-", "a.c-"])
	stream([[318, RIGHT, 7], [396, RIGHT, 8]], TOUGH)
	for k in 4: chain(320 + k * 18.0, RIGHT, 5)
	rows(306, ["A..-", "f..-", "c..-", "wa.-", "k..-"])
	stream([[396, RIGHT, 8], [408, LEFT, 8], [484, LEFT, 8]], TOUGH)
	for k in 4: chain(410 + k * 18.5, LEFT, 5)
	rows(406, ["..x-", "..a-", ".gC-", "..f-"])
	# Act 3: they roll. Now the moment counts, not the spot.
	say(478, "Wait for the right moment!")
	stream([[498, 0, 9], [562, 0, 10]], TOUGH * 0.8)
	for k in 9: pumpkin(500 + k * 7.0, -3.4 if k % 2 == 0 else 3.4, {"vx": 3.4 if k % 2 == 0 else -3.4, "r": 5.0})
	rows(486, ["A.c-", "..x-", "c.A-", "f.C-"])
	stream([[574, LEFT, 7], [646, LEFT, 7]], TOUGH * 0.8)
	for k in 10: pumpkin(576 + k * 7.0, 0, {"vx": 3.2 if k % 2 == 0 else -3.2, "r": 5.0})
	rows(566, ["..a-", "..x-", "..w-", "..A-", "..C-"])
	# Act 4: the giant field around the great prison
	say(660, "Light the whole field!")
	recruits(664, 0, 4)
	halt(676, [["", [[0.0, func(): vault(0.0, 9.0)], [1.0, func():
		stream([[40, 0, FULL], [150, 0, FULL]], TOUGH * 1.0)
		for k in 7: chain(42 + k * 15.6, -3.6 if k % 2 == 0 else 3.6, 4, 2.8)]]]])
	decor("gate", 720)
	coins(690, -2.0, 12, 0.35)
