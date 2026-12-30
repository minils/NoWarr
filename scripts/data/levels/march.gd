extends LevelBuilder
class_name March
## A march along the stream. The stream swings from side to side, and on the other side there is always something to win.
## Used by all levels that do not have a rule of their own yet; they differ in what they list as specials.

const SPECIALS := ["rune", "pen", "pumpkin", "bell", "portal", "crystal", "altar", "fork", "narrow"]
const BEATS := ["convoy", "special", "chest", "special", "forge", "special", "storm"]
const LAST := 120.0                ## the great horde at the end

var side := 1.0
var from := 0.0                    ## where the stream was at the end of the beat before
var wide := 3.0
var special := 0
var chests := 0

func _build() -> void:
	first_cage(4)
	wheat(33, 0, 4, 8)
	cage(44, 0, 4)
	coins(48, 0)
	side = 1.0 if rng.randf() < 0.5 else -1.0
	var d := 66.0
	var k := 0
	while d < lv.distance - LAST - 25.0:
		d += _beat(BEATS[k % BEATS.size()], d)
		k += 1
	_finale(lv.distance - LAST)

func _swing(d: float, len: float, load := 0.7) -> void:
	side = -side
	var cols := minf(9.0, 3.0 + d / 110.0)
	stream([[d, from, wide], [d + 9, side * 2.5, cols], [d + len, side * 2.5, cols]], load)
	from = side * 2.5; wide = cols

func _cls() -> int:
	var r := rng.randf()
	return 0 if r < 0.5 else (1 if r < 0.8 else 2)

func _beat(kind: String, d: float) -> float:
	var more := int(d / 200.0)     # later there is more to win
	match kind:
		"convoy":
			_swing(d, 90)
			convoy(d + 30, -side * 2.6, 6, 4 + more, 0 if d < 100.0 else _cls(), 1.0)
			return 90.0
		"forge":
			_swing(d, 88, 0.62)
			forge(d + 28, -side * 2.6)
			return 88.0
		"chest":
			_swing(d, 34)
			# Weapons in turn with more warriors, otherwise the squad outgrows the stream
			chests += 1
			if chests % 2 == 1: chest(d + 18, -side * 2.4)
			else: cage(d + 18, -side * 2.6, 6 + more, _cls())
			cage(d + 32, -side * 2.6, 3 + more, _cls())
			return 34.0
		"storm":
			say(d - 14, "A storm is coming!")
			stream([[d, from, wide], [d + 6, 0, 10], [d + 34, 0, 12], [d + 40, 0, 5]], 0.85)
			from = 0.0; wide = 5.0
			recruits(d + 36, -2.0, 2 + more, _cls()); coins(d + 38, 2.0)
			return 46.0
	if lv.specials.is_empty(): return _beat("chest", d)
	var what := lv.specials[special % lv.specials.size()]
	special += 1
	return _special(what, d, more)

func _special(what: String, d: float, more: int) -> float:
	match what:
		"rune":
			_swing(d, 36)
			rune(d + 20, -side * 2.0, 1 + more)
			cage(d + 34, -side * 2.6, 3 + more, _cls())
		"pen":
			_swing(d, 36)
			pen(d + 20, -side * 2.4, 4 + 2 * more, _cls())
		"pumpkin":
			# Tough, dense, and with the answer in the middle of it
			_swing(d, 40, 1.1)
			for k in 4: pumpkin(d + 10 + k * 7.5, side * 2.3)
			cage(d + 30, -side * 2.6, 4 + more, _cls())
			return 42.0
		"bell":
			stream([[d, from, wide], [d + 7, 0, 9], [d + 26, 0, 9], [d + 32, 0, 5]], 0.85)
			from = 0.0; wide = 5.0
			bell(d + 12, side * 2.2)
			cage(d + 34, -side * 2.6, 4 + more, _cls())
			return 38.0
		"portal":
			_swing(d, 40, 0.5)
			portal(d + 28, side * 2.5)
			cage(d + 36, -side * 2.6, 4 + more, _cls())
			return 42.0
		"crystal":
			# Shots through the crystal fan out over the whole crowd
			crystal(d + 8, side * 0.8)
			stream([[d, from, wide], [d + 10, 0, 11], [d + 34, 0, 11], [d + 38, 0, 5]], 0.85)
			from = 0.0; wide = 5.0
			chest(d + 40, side * 2.4)
			return 44.0
		"altar":
			_swing(d, 14)
			altars(d + 26, 5 + 2 * more, _cls())
			return 30.0
		"fork":
			put("wall", d + 14, 0, {"len": 12.0, "x0": -0.5, "x1": 0.5})
			_swing(d, 38)
			cage(d + 22, -side * 2.6, 4 + more, _cls())
		"narrow":
			put("wall", d + 16, 0, {"len": 3.0, "x0": 1.2 if side > 0 else -5.0, "x1": 5.0 if side > 0 else -1.2})
			_swing(d, 34)
			cage(d + 30, -side * 2.6, 3 + more, _cls())
	return 38.0

func _finale(d: float) -> void:
	say(d - 16, "The great horde!")
	forge(d - 4, -2.6 if from > 0.0 else 2.6, 2, 1.2, 0.3)
	stream([[d, from, wide], [d + 14, 0, 11], [d + 50, 0, FULL], [d + LAST - 8, 0, FULL]], 0.95)
	decor("gate", d + LAST - 4)
	coins(d + LAST - 14, 0, 10)
