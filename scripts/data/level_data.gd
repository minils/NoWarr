class_name LevelData
extends Resource
## Describes a level. build_events() reproducibly generates the track from it.

enum Place { GRAVEYARD, RUIN, CRYPT }

@export var title := ""
@export var theme: Place = Place.GRAVEYARD
@export var level_seed := 1
@export var slots := 12            ## number of sections before the boss
@export var horde := 10            ## enemies per section at the start
@export var horde_growth := 1.5    ## growth towards the end (1.5 = +150%)
@export var enemy_hp := 1.0
@export var brutes := 0.0          ## share of heavy enemies
@export var runners := 0.0         ## share of fast enemies
@export var recruits := 1.8        ## recruit camps per section
@export var chests := 1
@export var dividers := 0          ## forks
@export var narrows := 0           ## narrow passages
@export var boss_kind := 0         ## 0 skeleton knight, 1 necromancer
@export var boss_name := ""
@export var boss_hp := 120.0
@export var boss_calm := 1.0        ## above 1 the boss attacks less often and warns longer
@export var reward := 40

const SLOT := 13.0
const FIRST := 20.0

func length() -> float:
	return FIRST + slots * SLOT + 12.0

func build_events() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = level_seed
	var out := []
	var special := {}
	_place(special, "chest", chests, rng, 2)
	_place(special, "divider", dividers, rng, 1)
	_place(special, "narrow", narrows, rng, 1)
	# Two recruits right at the start, so that a single mistake does not end the level
	for c in 2: out.append({"t": "recruit", "d": 7.0 + c * 3.0, "x": 0.0, "cls": 0, "n": 1})
	var last_side := 1.0
	for i in slots:
		var d := FIRST + i * SLOT
		var side := -last_side if rng.randf() < 0.7 else last_side
		last_side = side
		var kind: String = special.get(i, "")
		# Camps on one side ...
		var camps := int(recruits) + (1 if rng.randf() < fmod(recruits, 1.0) else 0)
		if i < 2: camps = maxi(camps, 2)
		for c in camps:
			var roll := rng.randf()
			var cls := 0
			if i > 0 and roll > 0.80: cls = 2
			elif i > 0 and roll > 0.55: cls = 1
			out.append({"t": "recruit", "d": d + c * 3.2, "x": -side * rng.randf_range(2.3, 3.7),
				"cls": cls, "n": 2 if rng.randf() < 0.08 + 0.02 * i or (i == 0 and enemy_hp > 1.2) else 1})
		# ... the horde on the other
		var f := i / maxf(1.0, slots - 1.0)
		var n := roundi(horde * (1.0 + horde_growth * f))
		if i == 0: n = 3          # gentle start, since you begin with a single warrior
		else: n = roundi(n * minf(1.0, 0.25 + 0.1 * i))
		var hp := lerpf(1.0, enemy_hp, minf(1.0, i / 5.0))
		if kind == "chest":
			out.append({"t": "chest", "d": d + 1.0, "x": side * 2.2, "hp": (8.0 + 4.0 * i) * hp})
			d += 3.0
		elif kind == "divider":
			out.append({"t": "wall", "d": d - 1.0, "len": 11.0, "x0": -0.5, "x1": 0.5})
		elif kind == "narrow":
			out.append({"t": "wall", "d": d - 2.5, "len": 3.0, "x0": 1.2 if side < 0 else -5.0, "x1": 5.0 if side < 0 else -1.2})
		# The first columns arrive before the recruits: shoot first, then change lanes
		if i < 2 and kind == "": d -= 4.0 - i
		# A narrow column on one lane, so that a squad standing in front of it can hit all of it
		var cols := clampi(1 + (i + 1) / 2, 1, 5)
		for k in n:
			var ty := 0
			var r := rng.randf()
			if i < 2: ty = 0
			elif r < brutes: ty = 1
			elif r < brutes + runners: ty = 2
			var cx := side * 2.4 + ((k % cols) - (cols - 1) * 0.5) * 0.58
			out.append({"t": "enemy", "d": d + 3.0 + float(k / cols) * 0.72 + rng.randf() * 0.25,
				"x": clampf(cx + rng.randf_range(-0.12, 0.12), -4.4, 4.4), "ty": ty, "hp": hp})
		if rng.randf() < 0.6:
			var x := rng.randf_range(-3.0, 3.0)
			for c in 4: out.append({"t": "coin", "d": d + 7.0 + c * 1.1, "x": x})
	out.sort_custom(func(a, b): return a.d < b.d)
	return out

func _place(special: Dictionary, kind: String, count: int, rng: RandomNumberGenerator, first: int) -> void:
	for c in count:
		var i := clampi(first + int((c + rng.randf()) * (slots - first) / float(count)), first, slots - 1)
		for j in slots:
			var k := first + (i - first + j) % (slots - first)
			if not special.has(k):
				special[k] = kind
				break
