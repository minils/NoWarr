class_name LevelBuilder
extends RefCounted
## Base of all levels in scripts/data/levels. A level overrides _build() and places everything itself.
## Its backbone are rows of targets on three lanes, always four to six of them in view, and a stream of enemies
## that wanders across them. So there is a choice to make every three seconds. Distances are metres along the track.

const LANE := 3.0                  ## the outer lanes; the third one is in the middle
const LEFT := -2.6                 ## where the stream runs
const RIGHT := 2.6
const FULL := 13                   ## columns of a stream that fills the track
const GAP := 20.0                  ## metres of track between two rows of targets, about three seconds
const ROW := 1.8                   ## metres between two rows of the stream, and in a storm
const DENSE := 0.95
const VIEW := BattleSim.VIEW
const FAR := VIEW * BattleSim.SCROLL / BattleSim.PACE       ## metres the squad runs while a cart comes from the horizon to it
const AHEAD := 14.0                ## the stream walks towards the squad, so it arrives this much before its place on the track

var lv: LevelData
var rng := RandomNumberGenerator.new()
var out: Array = []
var _here := -1.0                  ## place whose strength counts during a halt
var _from := 0.0                   ## last halt
var _speed := BattleSim.SCROLL + BattleSim.E_SPEED[0]     ## how fast the stream comes closer
var _ids := 0
var _x := 0.0                      ## where the stream was in the row before
var _cols := 3.0

func _init(level: LevelData) -> void:
	lv = level
	rng.seed = lv.level_seed

func events() -> Array:
	_build()
	out.sort_custom(func(a, b): return a.d < b.d)
	return out

func _build() -> void:
	pass

## Firepower a squad should have at this place. During a halt time counts instead of metres.
func curve(d: float) -> float:
	return lv.might(d)

func place(d: float, speed: float) -> float:
	return d if _here < 0.0 else _here + d * BattleSim.SCROLL / speed

func put(t: String, d: float, x: float, more := {}) -> Dictionary:
	var e := {"t": t, "d": d, "x": x}.merged(more)
	out.append(e)
	return e

func thing(kind: String, d: float, x: float, w: float, hp: float, more := {}) -> Dictionary:
	return put("thing", d, x, {"kind": kind, "w": w, "hp": hp, "might": force(d)}.merged(more))

## Firepower for something to shoot open
func force(d: float) -> float:
	return curve(place(d, BattleSim.PACE))

func say(d: float, text: String) -> void: out.append({"t": "say", "d": d, "text": text})
func lane(d: float, x: float) -> void: out.append({"t": "lane", "d": d, "x": x})
func decor(kind: String, d: float, x := 0.0) -> void: put("decor", d, x, {"kind": kind})

# --- Rows of targets -------------------------------------------------------------

## Puts something on wheels or lets it float: it reaches the squad at d, but is in view for 15 seconds before
func ride(e: Dictionary) -> Dictionary:
	var d: float = e.d
	e.pace = BattleSim.PACE
	if _here >= 0.0: return e
	if d - _from >= FAR: e.d = d - FAR + VIEW
	elif _from == 0.0: e.d = d * BattleSim.PACE / BattleSim.SCROLL
	else:
		# After a halt they drop back into sight all together
		e.d = _from + 3.0 + VIEW
		e.eta = (d - _from) / BattleSim.SCROLL
	return e

## One row after another. The first three letters say what comes on the left, middle and right lane, see target(),
## the fourth where the stream is: < left, | middle, > right, = a storm across the whole width, - none.
## Works during a halt as well. Returns the place of the next row.
func rows(d: float, list: Array, load := 0.45, gap := GAP, on_wheels := true) -> float:
	var halted := _here >= 0.0
	var step := gap * BattleSim.PACE / BattleSim.SCROLL if halted else gap
	var calm := true
	for r: String in list:
		var storm := r.ends_with("=")
		if storm and calm and not halted: say(d - 18, "A storm is coming!")
		calm = not storm
		for k in 3:
			var from := out.size()
			target(r[k], d, (k - 1) * LANE)
			if on_wheels:
				for e in out.slice(from):
					if e.t == "thing": ride(e)
		_stream_to(r[3] if r.length() > 3 else "-", d, step, load)
		d += step
	return d

func _stream_to(where: String, d: float, step: float, load: float) -> void:
	var at := d + AHEAD
	var len := step
	if _here >= 0.0:
		# Same moment, but enemies are faster than carts
		at = d * _speed / BattleSim.PACE
		len = step * _speed / BattleSim.PACE
	if where == "-":
		_cols = 0.0
		return
	var cols := minf(8.0, 3.5 + place(d, BattleSim.PACE) / 160.0)
	var x := 0.0
	match where:
		"<": x = LEFT
		">": x = RIGHT
		"|": cols += 1.5
		"=": cols = 11.0
	if _cols == 0.0: _x = x
	stream([[at - len * 0.5, _x, maxf(2.0, _cols)], [at - len * 0.15, x, cols], [at + len * 0.5, x, cols]], load * (1.9 if where == "=" else 1.0), -1.0, DENSE if where == "=" else ROW)
	_x = x; _cols = cols

## What a letter of a row stands for. Later there is more to win.
func target(what: String, d: float, x: float) -> void:
	var more := int(place(d, BattleSim.PACE) / 180.0)
	match what:
		"c": cage(d, x, 4 + more)
		"k": cage(d, x, 3 + more, 1)
		"m": cage(d, x, 3 + more, 2)
		"C": cage(d, x, 11 + 3 * more, 0, 1.9)
		"x": chest(d, x)
		"g": gold(d, x, 8 + 3 * more)
		"a": arch(d, x, 3 + more)
		"A": arch(d, x, 9 + 3 * more, 0, 0.16)
		"w": convoy(d, x, 6, 3 + more)
		"f": forge(d, x)
		"r": rune(d, x, 1 + more)
		"b": bell(d, x)
		"p": portal(d, x)
		"y": crystal(d, x)
		"o": pumpkin(d, x, {"r": 4.6})
		"l": if x < 0.0: altars(d, 7 + 2 * more, rng.randi() % 3)
		".": pass
		_: push_error("Unknown target in a row: " + what)

## The arch of the called: every few hits one more warrior appears in it, as long as it is under fire. Whoever stands
## in it when the squad arrives joins. But first the dead who hold it have to go, and those that are left strike.
## secs: how long the expected firepower needs for each of them
func arch(d: float, x: float, dead: int, cls := 0, secs := 0.22) -> Dictionary:
	return thing("arch", d, x, 1.3, 1.0, {"count": -dead, "cls": cls, "cost": force(d) * secs * [1.0, 1.4, 1.4][cls]})

## Coins for upgrades instead of strength for now
func gold(d: float, x: float, n: int) -> void: thing("gold", d, x, 0.95, force(d) * 0.7, {"n": n})

# --- Enemies ---------------------------------------------------------------------

## The stream. Each point is [distance, x, columns]; in between it widens and wanders evenly.
## load: share of the expected firepower it takes to stop it. Above 1 the squad cannot hold it by shooting alone.
func stream(points: Array, load := 0.5, heavy := -1.0, gap := ROW) -> void:
	for k in points.size() - 1:
		var a: Array = points[k]
		var b: Array = points[k + 1]
		var d: float = a[0]
		while d < b[0]:
			var f: float = (d - a[0]) / (b[0] - a[0])
			_row(d, lerpf(a[1], b[1], f) + sin(d * 0.22) * 0.25, roundi(lerpf(a[2], b[2], f)), load, lv.brutes if heavy < 0.0 else heavy, gap)
			d += gap

func _row(d: float, x: float, cols: int, load: float, heavy: float, gap: float) -> void:
	if cols < 1: return
	var might := curve(place(d, _speed))
	var hp := clampf(load * might * gap / (cols * _speed), 0.3, 250.0)
	for c in cols:
		var r := rng.randf()
		put("enemy", d + rng.randf_range(-0.5, 0.5) * gap, clampf(x + (c - (cols - 1) * 0.5) * 0.6 + rng.randf_range(-0.24, 0.24), -4.4, 4.4),
			{"ty": 1 if r < heavy else (2 if r > 1.0 - lv.runners else 0), "hp": hp, "might": might})

## Takes the enemies out of a strip, so that shots can reach what is in there
func clear(d0: float, d1: float, x: float, w := 0.75) -> void:
	out = out.filter(func(e): return e.t != "enemy" or e.d < d0 or e.d > d1 or absf(e.x - x) > w)

## An easy crowd that falls like wheat
func wheat(d: float, x: float, cols: int, rows: int) -> void:
	for k in cols * rows: put("enemy", d + (k / cols) * 0.74 + rng.randf() * 0.25, x + (k % cols - (cols - 1) * 0.5) * 0.48, {"ty": 0, "hp": 0.3})

# --- Rewards ---------------------------------------------------------------------

func recruits(d: float, x: float, n: int, cls := 0) -> void:
	for k in n: put("recruit", d + k * 2.2, x, {"cls": cls, "n": 1})

func coins(d: float, x: float, n := 5, slope := 0.0) -> void:
	for k in n: put("coin", d + k * 1.1, x + k * slope)

## Everything below states how many seconds of the expected firepower it takes to open it
func chest(d: float, x: float, secs := 1.0) -> void: thing("chest", d, x, 0.95, force(d) * secs)

func cage(d: float, x: float, n: int, cls := 0, secs := 0.0) -> Dictionary:
	return thing("cage", d, x, 0.95, force(d) * (secs if secs > 0.0 else 0.4 + 0.09 * n), {"cls": cls, "n": n})

## A prison wagon: the longer it is under fire, the more cells burst, and each one frees n warriors at once
func convoy(d: float, x: float, cells: int, n: int, cls := 0, secs := 0.6) -> Dictionary:
	return thing("convoy", d, x, 1.25, force(d) * secs * cells, {"cells": cells, "n": n, "cls": cls, "gift": "warriors"})

## The same with weapons in it, one better than the other
func forge(d: float, x: float, cells := 2, secs := 1.4) -> Dictionary:
	return thing("convoy", d, x, 1.25, force(d) * secs * cells, {"cells": cells, "n": 0, "cls": 0, "gift": "weapon"})

## Several warriors behind a fence
func pen(d: float, x: float, n: int, cls := 0) -> void:
	_ids += 1
	thing("fence", d, x, 2.1, force(d) * 1.0, {"pen": _ids})
	for c in n: put("recruit", d + 1.4 + (c / 3) * 1.2, x + (c % 3 - 1) * 1.2, {"cls": cls, "n": 1, "pen": _ids})

## A level starts with a success even without steering: the first cages burst after a few shots, then comes an arch
func opening(n := 4) -> void:
	recruits(6, 0, 2)
	thing("cage", 20, 0, 0.95, 4.0, {"cls": 0, "n": n, "might": 0.0})
	wheat(33, 0, 4, 8)
	cage(44, 0, 4, 0, 0.25)
	coins(48, 0)

# --- Things that change the battle ---------------------------------------------------

const WALK := 2.2                  ## speed of ordinary skeletons

## A pumpkin carried along by the stream. It sets off others nearby; with vx it rolls across the track.
## Shots reach it through a gap in the ranks in front of it.
func pumpkin(d: float, x: float, more := {}) -> Dictionary:
	if not more.has("vx"): clear(d - 7.0, d + 0.6, x)
	return thing("pumpkin", d, x, 0.8, force(d) * 0.1, {"walk": WALK, "r": 3.8}.merged(more, true))

func rune(d: float, x: float, n := 1) -> void: thing("rune", d, x, 1.25, force(d) * 1.3, {"n": n})
func bell(d: float, x: float, more := {}) -> void: thing("bell", d, x, 0.9, force(d) * 0.4, more)
func portal(d: float, x: float, more := {}) -> void: thing("portal", d, x, 1.1, force(d) * 1.1, {"every": 0.4, "foe": clampf(force(d) * 0.035, 0.5, 250.0), "cls": 2, "n": 2 + int(place(d, BattleSim.PACE) / 180.0)}.merged(more, true))
func crystal(d: float, x: float) -> void: thing("crystal", d, x, 1.0, 1.0)

## Two gifts, but whoever takes one loses the other
func altars(d: float, n: int, cls := 0, more := {}) -> void:
	_ids += 1
	thing("altar", d, -LANE, 1.2, force(d) * 1.2, {"pair": _ids, "gift": "warriors", "cls": cls, "n": n}.merged(more))
	thing("altar", d, LANE, 1.2, force(d) * 1.2, {"pair": _ids, "gift": "weapon"}.merged(more))

## A wall of ice across the whole track. Each part: how long it holds in seconds, and how many warriors are frozen in it.
func ice(d: float, parts: Array, cls := 0) -> void:
	_ids += 1
	var w := 9.2 / parts.size()
	for k in parts.size():
		thing("ice", d, -4.6 + w * (k + 0.5), w * 0.5, force(d) * parts[k][0], {"wall": _ids, "n": parts[k][1], "cls": cls, "thick": parts[k][0]})

# --- Halts ---------------------------------------------------------------------------

## The squad holds its ground until all waves are beaten. push: how much faster than usual the enemies charge.
## waves: [[text, [[seconds after the start of the wave, Callable], ...]], ...]
## The callables place things as usual, but in metres ahead of the squad.
func halt(d: float, waves: Array, push := 4.6, stuck := false) -> void:
	var keep := out
	var speed := _speed
	_speed = BattleSim.E_SPEED[0] + push
	var list: Array = []
	var base := d
	for w in waves:
		var wave: Array = []
		for p in w[1]:
			out = []
			_cols = 0.0
			_here = base + p[0] * BattleSim.SCROLL       # the squad grows with time even if it does not move
			p[1].call()
			# What is beyond the horizon comes in later
			for e in out: wave.append(e.merged({"at": p[0] + maxf(0.0, e.d - VIEW) / (e.pace if e.has("pace") else _speed), "z": -minf(e.d, VIEW)}))
		wave.sort_custom(func(a, b): return a.at < b.at)
		list.append({"say": w[0], "list": wave})
		base += (wave[-1].at + 6.0) * BattleSim.SCROLL
	out = keep
	_here = -1.0
	_from = d
	_speed = speed
	_cols = 0.0
	out.append({"t": "halt", "d": d, "waves": list, "push": push, "stuck": stuck})

## Two roads: an endless line of prisoners' carts on one, enemies on the other. Only one can be under fire at a time.
## waves as in halt(); side: where the prisoners are. Rows of the waves must keep to the other side.
func crossing(d: float, side: float, waves: Array, n := 1, secs := 0.24) -> void:
	put("wall", d + 6.5, 0, {"len": 40.0, "x0": -0.35, "x1": 0.35})
	waves[0][1].push_front([0.0, func(): put("line", 1.0, side * 2.7, {"n": n, "secs": secs})])
	halt(d, waves)

## The last great target: a prison across the road that takes the whole squad and pays floor by floor, while its guards
## come from both sides. To be used within a halt.
func vault(x := 0.0, secs := 9.0, n := 4) -> void:
	put("thing", VIEW, x, {"kind": "vault", "w": 2.3, "hp": force(20) * secs, "might": force(20), "cells": 6, "n": n, "cls": 0, "gift": "warriors", "pace": 9.0, "stop": -15.0})

func finale(d: float, text := "The great prison!", load := 0.62) -> void:
	halt(d, [[text, [[0.0, func(): vault()], [0.5, func(): stream([[44, 0, 8], [70, 0, 10], [170, 0, FULL]], load)]]]])
	decor("gate", d + 45)
	coins(d + 14, 0, 12)
