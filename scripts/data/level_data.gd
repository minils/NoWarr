class_name LevelData
extends Resource
## Describes a level. build_events() reproducibly generates the track from it.

enum Place { GRAVEYARD, RUIN, CRYPT, FIELDS, FROST }
## What makes a level different from all others. NONE: a track made of sections, up to the great horde.
enum Rule { NONE, CHAIN, ESCORT, SIEGE, FLIGHT }
## Kinds of sections a track can be made of
const SECTIONS := ["open", "swarm", "cage", "rune", "chest", "fork", "narrow", "pumpkin", "fence", "bell", "portal", "crystal", "altar"]

@export var title := ""
@export var hint := ""             ## shown at the start: what is new in this level
@export var theme: Place = Place.GRAVEYARD
@export var level_seed := 1
@export var rule: Rule = Rule.NONE
@export var goal := "Keep your squad together"   ## what the second and third star are for
@export var star_at := Vector2(0.75, 0.92)       ## score needed for the second and third star, see BattleSim.score()
@export var builder: GDScript                    ## a hand-made level, see LevelBuilder; track and finale are ignored
@export var reach := 34.0                        ## how far the squad shoots; shorter brings the action closer
@export var distance := 0.0                      ## length of a hand-made level
@export var track: PackedStringArray = []   ## one entry of SECTIONS per section
@export var horde := 12            ## enemies in the last section, the first ones have only a few
@export var finale := 90           ## size of the great horde at the end
@export var enemy_hp := 1.0
@export var brutes := 0.0          ## share of heavy enemies
@export var runners := 0.0         ## share of fast enemies
@export var captives := 1.5        ## warriors per cage on average
@export var boss_name := ""        ## empty: the level ends with the great horde, without a boss
@export var boss_hp := 120.0
@export var boss_calm := 1.0       ## above 1 the boss attacks less often and warns longer
@export var grace := 0.0           ## distance at the start in which the last three warriors cannot fall
@export var reward := 40

const SLOT := 14.0
const FIRST := 44.0

func length() -> float:
	return distance if builder else FIRST + track.size() * SLOT + 4.0

## Expected damage per second in a section; everything that is shot open scales with it
func might(i: int) -> float:
	return 2.6 * (2.5 + 0.9 * i) * enemy_hp

func build_events() -> Array:
	if builder: return builder.new(self).events()
	var rng := RandomNumberGenerator.new()
	rng.seed = level_seed
	var out := []
	_opening(out, rng)
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	for i in track.size():
		side = -side if rng.randf() < 0.75 else side
		var from := out.size()
		_section(out, track[i], i, FIRST + i * SLOT, side, rng)
		# Lets the battle help a squad that has fallen behind
		for k in range(from, out.size()): out[k].might = might(i)
	# The great horde fills the whole track; a boss marches right behind it
	for k in finale:
		var ty := _kind(rng, 99)
		out.append({"t": "enemy", "d": length() + 36.0 + float(k / 13) * 0.74 + rng.randf() * 0.25, "x": (k % 13 - 6) * 0.62 + rng.randf_range(-0.15, 0.15),
			"ty": 0 if ty == 2 else ty, "hp": enemy_hp})
	out.sort_custom(func(a, b): return a.d < b.d)
	return out

## A sense of achievement within the first seconds, straight ahead and without any steering:
## a cage that bursts after a few shots, a crowd that falls like wheat, and a second cage as the reward
func _opening(out: Array, rng: RandomNumberGenerator) -> void:
	for c in 2: out.append({"t": "recruit", "d": 5.0 + c * 2.0, "x": 0.0, "cls": 0, "n": 1})
	out.append(_thing("cage", 15.0, 0.0, 0.95, 3.0, {"cls": 0, "n": 3}))
	for k in 14:
		out.append({"t": "enemy", "d": 27.0 + float(k / 4) * 0.8 + rng.randf() * 0.25, "x": (k % 4 - 1.5) * 0.5 + rng.randf_range(-0.1, 0.1), "ty": 0, "hp": 0.3})
	out.append(_thing("cage", 38.0, 0.0, 0.95, 8.0, {"cls": 1, "n": 2}))
	for c in 5: out.append({"t": "coin", "d": 42.0 + c * 1.1, "x": 0.0})

func _kind(rng: RandomNumberGenerator, i: int) -> int:
	var r := rng.randf()
	if i < 6: return 0
	return 1 if r < brutes else (2 if r < brutes + runners else 0)

func _cls(rng: RandomNumberGenerator, i: int) -> int:
	var r := rng.randf()
	return 0 if i == 0 or r < 0.55 else (1 if r < 0.8 else 2)

func _captives(rng: RandomNumberGenerator, i: int) -> int:
	return clampi(int(captives) + (1 if rng.randf() < fmod(captives, 1.0) else 0) + i / 24, 1, 5)

func _hp(i: int) -> float:
	return lerpf(1.0, enemy_hp, minf(1.0, i / 14.0))

## Enemies march in narrow columns on one lane, so that a squad in front of them can hit all of them
func _column(out: Array, rng: RandomNumberGenerator, i: int, d: float, x: float, share := 1.0, wide := 0) -> void:
	var f := i / maxf(1.0, track.size() - 1.0)
	var n := maxi(2, roundi((2.0 + horde * f) * share))
	var cols := wide if wide > 0 else clampi(1 + i / 4, 1, 5)
	for k in n:
		out.append({"t": "enemy", "d": d + float(k / cols) * 0.72 + rng.randf() * 0.25, "ty": _kind(rng, i), "hp": _hp(i),
			"x": clampf(x + ((k % cols) - (cols - 1) * 0.5) * 0.58 + rng.randf_range(-0.12, 0.12), -4.4, 4.4)})

func _thing(kind: String, d: float, x: float, w: float, hp: float, more := {}) -> Dictionary:
	return {"t": "thing", "kind": kind, "d": d, "x": x, "w": w, "hp": hp}.merged(more)

func _cage(out: Array, rng: RandomNumberGenerator, i: int, d: float, x: float) -> void:
	var n := _captives(rng, i)
	out.append(_thing("cage", d, x, 0.95, might(i) * (0.55 + 0.15 * n), {"cls": _cls(rng, i), "n": n}))

func _section(out: Array, kind: String, i: int, d: float, side: float, rng: RandomNumberGenerator) -> void:
	match kind:
		"open":
			_column(out, rng, i, d, side * 2.4)
			for c in 2: out.append({"t": "recruit", "d": d + 1.0 + c * 3.0, "x": -side * 2.8, "cls": _cls(rng, i), "n": 1})
		"swarm":
			# A short storm: twice the usual enemies across the track, then a rest at the campfires
			_column(out, rng, i, d, 0.0, 1.8, 12)
			for c in 2: out.append({"t": "recruit", "d": d + 8.0 + c * 2.5, "x": side * 2.6, "cls": _cls(rng, i), "n": 1})
		"rune":
			# Charge the stone, then clear the column that comes behind it on the other side
			out.append(_thing("rune", d, -side * 1.8, 1.25, might(i) * 1.5, {"n": 1 + i / 28}))
			_column(out, rng, i, d + 4.5, side * 2.4, 0.8)
		"chest":
			out.append({"t": "chest", "d": d + 1.0, "x": side * 2.2, "hp": might(i) * 1.1})
			_column(out, rng, i, d + 5.0, side * 2.4, 0.8)
			_cage(out, rng, i, d + 5.0, -side * 2.7)
		"fork":
			out.append({"t": "wall", "d": d, "len": 9.0, "x0": -0.5, "x1": 0.5})
			_column(out, rng, i, d + 2.0, side * 2.4)
			_cage(out, rng, i, d + 6.0, -side * 2.6)
		"narrow":
			out.append({"t": "wall", "d": d - 1.0, "len": 3.0, "x0": 1.2 if side < 0 else -5.0, "x1": 5.0 if side < 0 else -1.2})
			_column(out, rng, i, d + 4.0, side * 2.4)
			_cage(out, rng, i, d + 5.0, -side * 2.6)
		"pumpkin":
			# One pumpkin in the middle of a crowd that is too large to shoot one by one
			out.append(_thing("pumpkin", d + 2.0, side * 2.3, 0.8, might(i) * 0.35))
			_column(out, rng, i, d + 1.2, side * 2.3, 1.7, 6)
			_cage(out, rng, i, d + 5.0, -side * 2.6)
		"fence":
			# A pen across half of the track: open it and everyone behind it joins
			var id := 1000 + i
			out.append(_thing("fence", d + 1.0, -side * 2.5, 2.1, might(i) * 1.2, {"pen": id}))
			for c in 3 + i / 28: out.append({"t": "recruit", "d": d + 2.4 + (c / 3) * 1.2, "x": -side * 2.5 + (c % 3 - 1) * 1.2, "cls": _cls(rng, i), "n": 1, "pen": id})
			_column(out, rng, i, d + 3.0, side * 2.6, 0.8)
		"bell":
			# The horde fills the track; the bell throws it back
			out.append(_thing("bell", d, side * 2.0, 0.9, might(i) * 0.5))
			_column(out, rng, i, d + 0.5, 0.0, 1.3, 11)
			_cage(out, rng, i, d + 8.0, -side * 2.6)
		"portal":
			out.append(_thing("portal", d + 3.0, side * 2.4, 1.1, might(i) * 1.2, {"every": 0.75}))
			_column(out, rng, i, d, side * 2.4, 0.4)
			_cage(out, rng, i, d + 5.0, -side * 2.6)
		"crystal":
			# Shots through the crystal fan out over the whole crowd
			out.append(_thing("crystal", d - 1.0, side * 0.8, 1.0, 1.0))
			_column(out, rng, i, d + 3.0, 0.0, 1.4, 12)
			_cage(out, rng, i, d + 8.0, side * 2.6)
		"altar":
			# Two gifts, but whoever takes one loses the other
			var id := 2000 + i
			out.append(_thing("altar", d + 1.0, -2.5, 1.2, might(i) * 1.1, {"pair": id, "gift": "warriors", "cls": _cls(rng, i), "n": 3 + i / 28}))
			out.append(_thing("altar", d + 1.0, 2.5, 1.2, might(i) * 1.1, {"pair": id, "gift": "weapon"}))
			_column(out, rng, i, d + 6.0, side * 2.4, 0.8)
		_:
			_column(out, rng, i, d, side * 2.4)
			_cage(out, rng, i, d + 3.0, -side * 2.6)
	if rng.randf() < 0.6:
		var x := rng.randf_range(-3.0, 3.0)
		for c in 4: out.append({"t": "coin", "d": d + 7.0 + c * 1.1, "x": x})
