class_name LevelBuilder
extends RefCounted
## Base of the hand-made levels in scripts/data/levels. A level overrides _build() and places everything itself,
## in four acts: show the idea, make more of it, turn it around, climax. Distances are metres along the track.

const LEFT := -2.6
const RIGHT := 2.6
const FULL := 13                   ## columns of a horde that fills the track

var lv: LevelData
var rng := RandomNumberGenerator.new()
var out: Array = []
var strength := 6.0                ## expected damage per second at the start
var growth := 0.2                  ## and how much it grows per metre
var _here := 0.0                   ## place whose strength counts during a halt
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

## Everything that is shot open scales with this
func might(d: float) -> float:
	return strength + growth * d

func put(t: String, d: float, x: float, more := {}) -> Dictionary:
	var e := {"t": t, "d": d, "x": x}.merged(more)
	out.append(e)
	return e

func thing(kind: String, d: float, x: float, w: float, hp: float, more := {}) -> Dictionary:
	return put("thing", d, x, {"kind": kind, "w": w, "hp": hp, "might": might(d)}.merged(more))

func say(d: float, text: String) -> void: out.append({"t": "say", "d": d, "text": text})
func lane(d: float, x: float) -> void: out.append({"t": "lane", "d": d, "x": x})
func decor(kind: String, d: float, x := 0.0) -> void: put("decor", d, x, {"kind": kind})

func recruits(d: float, x: float, n: int, cls := 0) -> void:
	for k in n: put("recruit", d + k * 2.2, x, {"cls": cls, "n": 1})

func coins(d: float, x: float, n := 5, slope := 0.0) -> void:
	for k in n: put("coin", d + k * 1.1, x + k * slope)

func chest(d: float, x: float) -> void: put("chest", d, x, {"hp": might(d) * 1.1, "might": might(d)})

func cage(d: float, x: float, n: int, cls := 0, hard := 1.0) -> Dictionary:
	return thing("cage", d, x, 0.95, might(d) * (0.5 + 0.14 * n) * hard, {"cls": cls, "n": n})

## A crowd of cols times rows. Share of heavy ones and fast ones as in the level.
func horde(d: float, x: float, cols: int, rows: int, hp := 1.0, heavy := -1.0) -> Array:
	var from := out.size()
	for k in cols * rows:
		var r := rng.randf()
		var b := lv.brutes if heavy < 0.0 else heavy
		var ty := 1 if r < b else (2 if r > 1.0 - lv.runners else 0)
		put("enemy", d + (k / cols) * 0.74 + rng.randf() * 0.25, clampf(x + (k % cols - (cols - 1) * 0.5) * 0.6 + rng.randf_range(-0.12, 0.12), -4.4, 4.4),
			{"ty": ty, "hp": lv.enemy_hp * (1.0 if ty == 1 else hp), "might": might(d)})
	return out.slice(from)

## A pumpkin sets off others within 3 m. With walk it is carried along by the horde, with vx it rolls across the track.
func pumpkin(d: float, x: float, more := {}) -> Dictionary:
	return thing("pumpkin", d, x, 0.8, might(d) * 0.12, more)

## The first cage bursts after a few shots, so that every level starts with a success even without steering
func first_cage(n: int) -> void:
	recruits(5, 0, 2)
	thing("cage", 14, 0, 0.95, 3.0, {"cls": 0, "n": n, "might": 0.0})

## An easy crowd that falls like wheat
func wheat(d: float, x: float, cols: int, rows: int) -> void:
	for e in horde(d, x, cols, rows, 0.2, 0.0):
		e.ty = 0; e.might = 0.0; e.x = x + (e.x - x) * 0.75       # narrow enough for a squad that does not move

const WALK := 1.3                  ## speed of ordinary skeletons

## Several warriors behind a fence
func pen(d: float, x: float, n: int, cls := 0) -> void:
	_ids += 1
	thing("fence", d, x, 2.1, might(d) * 1.1, {"pen": _ids})
	for c in n: put("recruit", d + 1.4 + (c / 3) * 1.2, x + (c % 3 - 1) * 1.2, {"cls": cls, "n": 1, "pen": _ids})

## A wall of ice across the whole track. Each part: how long it holds in seconds, and how many warriors are frozen in it.
func ice(d: float, parts: Array, cls := 0) -> void:
	_ids += 1
	var w := 9.2 / parts.size()
	for k in parts.size():
		thing("ice", d, -4.6 + w * (k + 0.5), w * 0.5, might(d) * parts[k][0], {"wall": _ids, "n": parts[k][1], "cls": cls, "thick": parts[k][0]})

## The squad holds its ground until all waves are beaten. push: how much faster than usual the enemies charge.
func halt(d: float, waves: Array, push := 2.4, stuck := false) -> void:
	out.append({"t": "halt", "d": d, "waves": waves, "push": push, "stuck": stuck})

## One wave of a halt. fill() places things as usual, but in metres ahead of the squad;
## each entry of parts is [seconds after the start of the wave, Callable].
func wave(d: float, text: String, parts: Array) -> Dictionary:
	var keep := out
	var list: Array = []
	for p in parts:
		out = []
		p[1].call()
		for e in out:
			e.at = p[0]; e.z = -e.d
			if e.has("might"):
				# Metres ahead of the squad say nothing about its strength
				var f := might(d) / maxf(0.01, e.might)
				if e.t != "enemy": e.hp *= f
				e.might = might(d)
			list.append(e)
	out = keep
	list.sort_custom(func(a, b): return a.at < b.at)
	return {"say": text, "list": list}
