class_name LevelBuilder
extends RefCounted
## Base of all levels in scripts/data/levels. A level overrides _build() and places everything itself.
## Its backbone is the stream: enemies come without a pause and change lanes, and next to them there is
## something worth shooting at. Distances are metres along the track.

const LEFT := -2.6
const RIGHT := 2.6
const FULL := 13                   ## columns of a stream that fills the track
const ROW := 0.8                  ## metres between two rows of the stream
const ENTRY := 46.0                ## where the waves of a halt appear

var lv: LevelData
var rng := RandomNumberGenerator.new()
var out: Array = []
var _here := -1.0                  ## place whose strength counts during a halt
var _speed := BattleSim.SCROLL + BattleSim.E_SPEED[0]     ## how fast the stream comes closer
var _ids := 0

func _init(level: LevelData) -> void:
	lv = level
	rng.seed = lv.level_seed

func events() -> Array:
	_build()
	out.sort_custom(func(a, b): return a.d < b.d)
	return out

func _build() -> void:
	pass

func might(d: float) -> float:
	return lv.might(_here if _here >= 0.0 else d)

func put(t: String, d: float, x: float, more := {}) -> Dictionary:
	var e := {"t": t, "d": d, "x": x}.merged(more)
	out.append(e)
	return e

func thing(kind: String, d: float, x: float, w: float, hp: float, more := {}) -> Dictionary:
	return put("thing", d, x, {"kind": kind, "w": w, "hp": hp, "might": might(d)}.merged(more))

func say(d: float, text: String) -> void: out.append({"t": "say", "d": d, "text": text})
func lane(d: float, x: float) -> void: out.append({"t": "lane", "d": d, "x": x})
func decor(kind: String, d: float, x := 0.0) -> void: put("decor", d, x, {"kind": kind})

# --- Enemies ---------------------------------------------------------------------

## The stream. Each point is [distance, x, columns]; in between it widens and wanders evenly.
## load: share of the expected firepower it takes to stop it. Above 1 the squad cannot hold it by shooting alone.
func stream(points: Array, load := 0.5, heavy := -1.0) -> void:
	for k in points.size() - 1:
		# Every now and then it thins out for a second: the moment to aim at something else
		var a: Array = points[k]
		var b: Array = points[k + 1]
		var d: float = a[0]
		while d < b[0]:
			var f: float = (d - a[0]) / (b[0] - a[0])
			_row(d, lerpf(a[1], b[1], f) + sin(d * 0.22) * 0.25, roundi(lerpf(a[2], b[2], f) * (0.5 if fmod(d, 27.0) < 7.0 else 1.0)), load, lv.brutes if heavy < 0.0 else heavy)
			d += ROW

func _row(d: float, x: float, cols: int, load: float, heavy: float) -> void:
	if cols < 1: return
	var hp := clampf(load * might(d) * ROW / (cols * _speed), 0.3, 60.0)
	for c in cols:
		var r := rng.randf()
		put("enemy", d + rng.randf_range(-0.4, 0.4), clampf(x + (c - (cols - 1) * 0.5) * 0.6 + rng.randf_range(-0.24, 0.24), -4.4, 4.4),
			{"ty": 1 if r < heavy else (2 if r > 1.0 - lv.runners else 0), "hp": hp, "might": might(d)})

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
func chest(d: float, x: float, secs := 0.9) -> void: put("chest", d, x, {"hp": might(d) * secs, "might": might(d)})

func cage(d: float, x: float, n: int, cls := 0, secs := 0.0) -> Dictionary:
	return thing("cage", d, x, 0.95, might(d) * (secs if secs > 0.0 else 0.4 + 0.08 * n), {"cls": cls, "n": n})

## A prison wagon: the longer it is under fire, the more cells burst, and each one frees n warriors at once.
## It flees from the squad, so that it stays in range for about 25 / (7 * (1 - drive)) seconds.
## Nothing else should come onto its lane until 60 m further on.
func convoy(d: float, x: float, cells: int, n: int, cls := 0, secs := 1.3, drive := 0.62) -> Dictionary:
	return thing("convoy", d, x, 1.25, might(d) * secs * cells, {"cells": cells, "n": n, "cls": cls, "gift": "warriors", "drive": drive})

## The same with weapons in it, one better than the other
func forge(d: float, x: float, cells := 2, secs := 1.9, drive := 0.62) -> Dictionary:
	return thing("convoy", d, x, 1.25, might(d) * secs * cells, {"cells": cells, "n": 0, "cls": 0, "gift": "weapon", "drive": drive})

## Several warriors behind a fence
func pen(d: float, x: float, n: int, cls := 0) -> void:
	_ids += 1
	thing("fence", d, x, 2.1, might(d) * 1.0, {"pen": _ids})
	for c in n: put("recruit", d + 1.4 + (c / 3) * 1.2, x + (c % 3 - 1) * 1.2, {"cls": cls, "n": 1, "pen": _ids})

## The first cage bursts after a few shots, so that every level starts with a success even without steering
func first_cage(n: int) -> void:
	recruits(6, 0, 2)
	thing("cage", 20, 0, 0.95, 4.0, {"cls": 0, "n": n, "might": 0.0})

# --- Things that change the battle ---------------------------------------------------

const WALK := 2.2                  ## speed of ordinary skeletons

## A pumpkin carried along by the stream. It sets off others nearby; with vx it rolls across the track.
## Shots reach it through a gap in the ranks in front of it.
func pumpkin(d: float, x: float, more := {}) -> Dictionary:
	if not more.has("vx"): clear(d - 7.0, d + 0.6, x)
	return thing("pumpkin", d, x, 0.8, might(d) * 0.1, {"walk": WALK, "r": 3.8}.merged(more, true))

func rune(d: float, x: float, n := 1) -> void: thing("rune", d, x, 1.25, might(d) * 1.3, {"n": n})
func bell(d: float, x: float, more := {}) -> void: thing("bell", d, x, 0.9, might(d) * 0.4, more)
func portal(d: float, x: float, more := {}) -> void: thing("portal", d, x, 1.1, might(d) * 1.0, {"every": 0.14, "foe": clampf(might(d) * 0.022, 0.5, 60.0)}.merged(more, true))
func crystal(d: float, x: float) -> void: thing("crystal", d, x, 1.0, 1.0)

## Two gifts, but whoever takes one loses the other
func altars(d: float, n: int, cls := 0, more := {}) -> void:
	_ids += 1
	thing("altar", d, LEFT, 1.2, might(d) * 1.2, {"pair": _ids, "gift": "warriors", "cls": cls, "n": n}.merged(more))
	thing("altar", d, RIGHT, 1.2, might(d) * 1.2, {"pair": _ids, "gift": "weapon"}.merged(more))

## A wall of ice across the whole track. Each part: how long it holds in seconds, and how many warriors are frozen in it.
func ice(d: float, parts: Array, cls := 0) -> void:
	_ids += 1
	var w := 9.2 / parts.size()
	for k in parts.size():
		thing("ice", d, -4.6 + w * (k + 0.5), w * 0.5, might(d) * parts[k][0], {"wall": _ids, "n": parts[k][1], "cls": cls, "thick": parts[k][0]})

# --- Halts ---------------------------------------------------------------------------

## The squad holds its ground until all waves are beaten. push: how much faster than usual the enemies charge.
## waves: [[text, [[seconds after the start of the wave, Callable], ...]], ...]
## The callables place things as usual, but in metres ahead of the squad.
func halt(d: float, waves: Array, push := 4.6, stuck := false) -> void:
	var keep := out
	var speed := _speed
	_here = d
	_speed = BattleSim.E_SPEED[0] + push
	var list: Array = []
	var base := d
	for w in waves:
		var wave: Array = []
		for p in w[1]:
			out = []
			_here = base + p[0] * BattleSim.SCROLL       # the squad grows with time even if it does not move
			p[1].call()
			# What is further away than the entry comes in later
			for e in out: wave.append(e.merged({"at": p[0] + maxf(0.0, e.d - ENTRY) / _speed, "z": -minf(e.d, ENTRY)}))
		wave.sort_custom(func(a, b): return a.at < b.at)
		list.append({"say": w[0], "list": wave})
		base += (wave[-1].at + 3.0) * BattleSim.SCROLL
	out = keep
	_here = -1.0
	_speed = speed
	out.append({"t": "halt", "d": d, "waves": list, "push": push, "stuck": stuck})
