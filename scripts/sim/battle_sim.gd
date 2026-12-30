class_name BattleSim
extends RefCounted
## Complete game logic of a battle, without graphics. Fixed 30 Hz tick.
## Coordinates: x across, z runs towards the squad (squad at z = 0, enemies at z < 0).

const DT := 1.0 / 30.0
const HALF := 4.6
const VIEW := 58.0
const SCROLL := 7.0
const MAX_ENEMIES := 700
const MAX_SHOWN := 90
const SPACING := 0.37
const CARGO := 20                  ## what the harvest wagon can lose
const BANNER := 3                  ## enemies it takes to tear down a banner
const PATIENCE := 3.2             ## seconds a wall of ice can hold up a squad at most
const SIEGE := 16.0                ## and the great prison
const RELIEF := 25.0               ## seconds until reinforcements can come again
const DOZE := 10.0                 ## seconds without steering after which nobody helps any more
const SHOCK := 0.6                 ## seconds between two hits on the wagon or a banner
const CHASE := 12.0                ## largest lead over the avalanche

enum Cls { ARCHER, KNIGHT, MAGE }
enum State { RUN, BOSS, WON, LOST }

const RATE := [3.6, 1.6, 1.3]      ## shots per second
const DAMAGE := [1.0, 1.6, 1.8]
const GUARD := 3                   ## hits a knight can take
const SPEED := [42.0, 32.0, 28.0]
const E_HP := [1.0, 7.0, 0.8]
const E_SPEED := [2.2, 1.7, 5.5]
const E_HIT := [1, 3, 1]
const E_RADIUS := [0.42, 0.62, 0.42]
const WEAPONS := ["Bolts", "Rapid fire", "Rune bolts", "Piercing", "Split shot", "Fire bolts", "Heavy bolts", "Storm of bolts", "Master runes"]
## What each of them adds to the ones before: [rate, damage, enemies passed at full force, side shots, reach of the fire]
const ARMS := [[1.0, 1.0, 0, 0, 0.0], [1.5, 1.0, 0, 0, 0.0], [1.5, 1.5, 0, 0, 0.0], [1.5, 1.6, 1, 0, 0.0], [1.5, 1.6, 1, 1, 0.0],
	[1.5, 1.8, 1, 1, 1.0], [1.5, 2.6, 1, 1, 1.0], [2.0, 2.7, 1, 1, 1.0], [2.0, 3.8, 1, 1, 1.2]]
const RUSH := 14.0                 ## this close enemies break ranks and run straight at the squad, so nobody gets past it
const SWERVE := 8.0                ## how fast they can move sideways then
const STAND := 7.5                 ## heavy ones stop at this distance while the squad stands still, and throw bones
const THROW := 2.4                 ## seconds between two throws
const PACE := 3.8                  ## how fast carts come closer. The squad catches up with them, so they stay in view for 15 seconds.
const LINE := 3.3                  ## metres between two carts of a line of prisoners
const RANK := 0.46                 ## metres between two rows of warriors in front of an arch
const BOXES := ["cage", "chest", "gold", "convoy"]     ## whoever runs into one that is still closed gets hurt

var level: LevelData
var rng := RandomNumberGenerator.new()
var state: int = State.RUN
var time := 0.0
var travelled := 0.0
var length := 0.0
var end_time := 0.0
var events: Array = []             ## [name, x, z, extra] for sound and effects

# Squad
var count := [1, 0, 0]
var guard := GUARD
var sx := 0.0
var psx := 0.0
var target_x := 0.0
var weapon := 0
var acc := [0.0, 0.0, 0.0]
var slot_x := PackedFloat32Array()
var slot_z := PackedFloat32Array()
var slot_cls := PackedInt32Array()
var radius := 0.4
var mul_damage := 1.0
var mul_rate := 1.0
var mul_coin := 1.0
var coins := 0.0
var kills := 0
var peak := 1

# Enemies (parallel arrays, removed by swapping with the last one)
var en := 0
var ex := PackedFloat32Array(); var ez := PackedFloat32Array()
var epx := PackedFloat32Array(); var epz := PackedFloat32Array()
var ehp := PackedFloat32Array(); var eoff := PackedFloat32Array()
var ety := PackedInt32Array(); var eflash := PackedFloat32Array()
var esize := PackedFloat32Array()  ## tougher ones are larger

# Projectiles
var bn := 0
var bx := PackedFloat32Array(); var bz := PackedFloat32Array(); var bpz := PackedFloat32Array()
var bvx := PackedFloat32Array(); var bfan := PackedInt32Array()
var bdmg := PackedFloat32Array(); var bkind := PackedInt32Array(); var bpierce := PackedInt32Array()

var recruits: Array = []
var things: Array = []             ## everything that reacts to shots, see LevelBuilder
var lines: Array = []              ## endless rows of prisoners' carts at a crossing
var walls: Array = []
var pickups: Array = []
var hazards: Array = []
var boss: Dictionary = {}

# Rules of single levels, see LevelData.Rule
var scroll := SCROLL               ## current speed of the track; 0 while the squad holds its ground
var halt: Dictionary = {}          ## the siege going on right now: {waves, wave, t, push}
var wagon: Dictionary = {}         ## the harvest wagon in front of the squad, keeps its lane like everybody else
var banners: Array = []            ## what the squad defends during a siege
var decor: Array = []              ## scenery that belongs to one spot of the track
var chase := INF                   ## distance of the avalanche behind the squad
var bites := 0                     ## how often the avalanche has caught the squad
var relief := -INF                 ## when the last reinforcements came
var reliefs := 3                   ## how often they can still come
var fallen := 0                    ## warriors lost so far
var joined := 1                    ## and all who ever marched along
var slipped := 0                   ## enemies that reached the squad or got past it
var blasted := 0                   ## enemies that fell to explosions
var rescued := 0                   ## prisoners freed from the lines at a crossing

var _uid := 0
var _idle := 0.0                   ## seconds since the squad last left its spot
var _spot := 0.0
var _queue: Array
var _next := 0
var _toll := 3.0                   ## warriors that enemies may still cost right now, see _pay()
var _waves := 0                    ## waves of all halts together
var _waves_done := 0
var _marks: Array = []             ## things that happen when the squad reaches a spot: halts, lane changes, messages
const COLS := 20
const ROWS := 64
var _head := PackedInt32Array()
var _link := PackedInt32Array()

func _init(lv: LevelData, up: Dictionary = {}) -> void:
	level = lv
	rng.seed = lv.level_seed * 7919 + 13
	length = lv.length()
	for e in lv.build_events():
		if e.t in ["halt", "lane", "say"]:
			_marks.append(e)
			_waves += e.get("waves", []).size()
		else: _queue.append(e)
	if lv.rule == LevelData.Rule.ESCORT: wagon = {"x": 0.0, "px": 0.0, "z": -5.8, "goal": 0.0, "cargo": CARGO, "flash": 0.0}
	if lv.rule == LevelData.Rule.FLIGHT: chase = CHASE
	if not wagon.is_empty() and not _marks.is_empty() and _marks[0].t == "lane" and _marks[0].d <= 0.0:
		wagon.goal = _marks[0].x; wagon.x = wagon.goal; wagon.px = wagon.goal
	count = [1 + int(up.get("start", 0)), 0, 0]
	joined = count[0]
	mul_damage = 1.0 + 0.10 * int(up.get("damage", 0))
	mul_rate = 1.0 + 0.06 * int(up.get("rate", 0))
	mul_coin = 1.0 + 0.15 * int(up.get("coin", 0))
	for a in [ex, ez, epx, epz, ehp, eoff, eflash, esize]: a.resize(MAX_ENEMIES)
	ety.resize(MAX_ENEMIES)
	_link.resize(MAX_ENEMIES)
	_head.resize(COLS * ROWS)
	_head.fill(-1)
	for a in [bx, bz, bpz, bdmg, bvx]: a.resize(512)
	bfan.resize(512)
	bkind.resize(512); bpierce.resize(512)
	_reform()

func total() -> int:
	return count[0] + count[1] + count[2]

## What the current weapon can do, see ARMS. Beyond the last one every further find adds a little.
func arms() -> Array:
	var a: Array = ARMS[mini(weapon, ARMS.size() - 1)].duplicate()
	a[1] *= 1.0 + 0.15 * maxi(0, weapon - ARMS.size() + 1)
	return a

## Theoretical damage per second, for display and balancing. Mages hit several enemies at once.
func dps() -> float:
	var a := arms()
	var d: float = count[0] * RATE[0] * DAMAGE[0] * (1.0 + 0.35 * a[2] + 0.25 * a[3] + 0.25 * a[4]) + count[1] * RATE[1] * DAMAGE[1] * 1.35 + count[2] * RATE[2] * DAMAGE[2] * 2.5
	return d * mul_rate * mul_damage * a[0] * a[1]

func progress() -> float:
	# Waves of a halt count like some metres of track
	return clampf((travelled + _waves_done * 25.0) / (length + _waves * 25.0), 0.0, 1.0)

func step() -> void:
	time += DT
	psx = sx
	_toll = minf(_toll + maxf(1.0, total() * 0.06) * DT, maxf(3.0, total() * 0.08))
	if state == State.WON or state == State.LOST:
		end_time += DT
	# The track slows down softly for a halt, but a wall of ice stops everybody at once
	var pace := SCROLL if state == State.RUN and halt.is_empty() else 0.0
	scroll = 0.0 if _blocked() else move_toward(scroll, pace, 14.0 * DT)
	travelled += scroll * DT
	_spawn()
	_reach_marks()
	_run_halt()
	_run_lines()
	_move_squad()
	if state != State.LOST and state != State.WON: _fire()
	_move_things(scroll * DT)
	_move_wagon()
	_move_enemies()
	_avalanche()
	_build_grid()
	_move_bullets()
	_open_things()
	if state == State.BOSS: _boss()
	_hazards()
	if state == State.RUN and halt.is_empty() and travelled >= length: _enter_boss()

## How well the goal of the level was reached, 0 to 1
func score() -> float:
	match level.rule:
		LevelData.Rule.CHAIN: return blasted / float(kills + slipped) if kills + slipped > 0 else 1.0
		LevelData.Rule.ESCORT: return wagon.cargo / float(CARGO)
		LevelData.Rule.SIEGE: return banners.filter(func(b): return b.hp > 0).size() / float(maxi(1, banners.size()))
		LevelData.Rule.FLIGHT: return maxf(0.0, 1.0 - bites * 0.2)
		LevelData.Rule.CROSSING: return minf(1.0, rescued / float(level.quota))
	return 1.0 - fallen / float(joined)

## One star for the victory, two more for the goal of the level
func stars() -> int:
	if state != State.WON: return 0
	return 1 + int(score() >= level.star_at.x) + int(score() >= level.star_at.y)

# --- Track ---------------------------------------------------------------

func _spawn(view := VIEW) -> void:
	while _next < _queue.size() and _queue[_next].d - travelled < view:
		var q: Dictionary = _queue[_next]
		_next += 1
		_place(q, -(q.d - travelled))

func _place(q: Dictionary, z: float) -> void:
	if q.has("eta"): z = -VIEW
	var help := aid(q.get("might", 0.0))
	var hold := help * _pressure(q.get("might", 0.0), 0.6)     # how long things stay closed
	match q.t:
		"enemy":
			# Weaker enemies first, so that a stream stays a stream; only then fewer
			if help > 0.5 or rng.randf() < help * 2.0: add_enemy(q.x, z, q.ty, q.hp * maxf(help * help, 0.05) * _pressure(q.get("might", 0.0)))
		"recruit": recruits.append({"id": uid(), "x": q.x, "z": z, "cls": q.cls, "n": q.n, "pen": q.get("pen", 0), "free": false})
		"thing": _add_thing(q.merged({"hp": q.hp * hold, "cost": q.get("cost", 0.0) * hold, "foe": q.get("foe", 1.0) * help * hold}, true), z)
		"line": lines.append(q.merged({"id": uid(), "made": 0, "age": 0.0}))
		"wall": walls.append({"id": uid(), "x0": q.x0, "x1": q.x1, "z": z, "len": q.len})
		"coin": pickups.append({"x": q.x, "z": z})
		"banner": banners.append({"id": uid(), "x": q.x, "z": z, "hp": BANNER, "flash": 0.0})
		"decor": decor.append({"id": uid(), "x": q.x, "z": z, "kind": q.kind})

func _add_thing(q: Dictionary, z: float) -> Dictionary:
	var t := q.merged({"id": uid(), "z": z, "max": q.hp, "flash": 0.0, "wait": 0.5, "left": q.get("cells", 0)}, true)
	things.append(t)
	return t

# --- Rules of single levels --------------------------------------------------

func _reach_marks() -> void:
	while not _marks.is_empty() and travelled >= _marks[0].d:
		var m: Dictionary = _marks.pop_front()
		match m.t:
			"say": events.append(["say", 0.0, 0.0, m.text])
			"lane": if not wagon.is_empty(): wagon.goal = m.x
			"halt": halt = {"waves": m.waves, "push": m.push, "wave": -1, "t": 0.0, "list": [], "stuck": m.get("stuck", false)}

## A halt goes on until its last wave is beaten. A wave starts once the one before it is nearly gone.
func _run_halt() -> void:
	if halt.is_empty() or state != State.RUN: return
	halt.t += DT
	if halt.list.is_empty() and en <= (0 if halt.wave + 1 >= halt.waves.size() else 10) and not things.any(func(t): return t.kind in ["portal", "vault"]):
		if halt.wave + 1 >= halt.waves.size():
			# What stands around in a siege would only be in the way afterwards
			for i in range(things.size() - 1, -1, -1):
				if things[i].get("camp", false):
					events.append(["shatter", things[i].x, things[i].z, things[i].kind])
					things.remove_at(i)
			# Whoever is still waiting in a line is driven away
			for t in things:
				if t.has("line"): t.pace = -8.0
			lines.clear()
			_waves_done += 1
			halt = {}
			events.append(["halt_end", 0.0, -12.0, null])
			return
		_waves_done += int(halt.wave >= 0)
		halt.wave += 1
		halt.t = 0.0
		halt.list = halt.waves[halt.wave].list.duplicate()
		var text: String = halt.waves[halt.wave].get("say", "")
		if text != "": events.append(["say", 0.0, 0.0, text])
	while not halt.list.is_empty() and halt.list[0].at <= halt.t: _place(halt.list[0], halt.list[0].z); halt.list.pop_front()

## A line of prisoners' carts at a crossing never ends. The first one waits in front of the squad, the others close up.
func _run_lines() -> void:
	for l in lines:
		l.age += DT
		var row: Array = things.filter(func(t): return t.get("line", 0) == l.id)
		var might := level.might(travelled + l.age * SCROLL)
		while row.size() < 11:
			# Every fifth cart is a big one
			var big: bool = l.made % 5 == 4
			l.made += 1
			var n: int = l.n * (4 if big else 1)
			var hp: float = might * aid(might) * l.secs * n * (0.8 if big else 1.0)
			var z: float = -30.0 if row.is_empty() else row[-1].z - LINE
			row.append(_add_thing({"kind": "cage", "x": l.x, "w": 1.2, "hp": hp * _pressure(might, 0.6), "cls": (l.made / 5) % 3 if big else 0, "n": n, "pace": 9.0, "line": l.id, "might": might}, z))
		for k in row.size(): row[k].stop = -8.5 if k == 0 else row[k - 1].z - LINE

## A wall of ice in front of the squad: nobody gets through before one of its parts breaks
func _blocked() -> bool:
	for t in things:
		if t.kind == "ice" and t.z > -radius - 1.6:
			# Nobody has to stand in front of the same wall forever
			for o in things:
				if o.kind == "ice" and o.wall == t.wall: o.hp = minf(o.hp, dps() * PATIENCE)
			return true
	return false

func _move_wagon() -> void:
	if wagon.is_empty(): return
	wagon.px = wagon.x
	wagon.flash = maxf(0.0, wagon.flash - DT * 5.0)
	if halt.is_empty(): wagon.x = move_toward(wagon.x, wagon.goal, 4.0 * DT)

## In the middle of a stream the wagon and the banners lose one piece after another, not all at once
func _hit_wagon(n: int) -> void:
	if time < wagon.get("safe", 0.0): return
	wagon.safe = time + SHOCK * 2.0
	wagon.cargo = maxi(0, wagon.cargo - n)
	wagon.flash = 1.0
	events.append(["cargo", wagon.x, wagon.z, n])

func _tear_banner(x: float, n: int) -> void:
	var best: Dictionary = {}
	for b in banners:
		if b.hp > 0 and (best.is_empty() or absf(b.x - x) < absf(best.x - x)): best = b
	if best.is_empty() or time < best.get("safe", 0.0): return
	best.safe = time + SHOCK
	best.hp = maxi(0, best.hp - n)
	best.flash = 1.0
	events.append(["banner_down" if best.hp == 0 else "banner_hit", best.x, best.z, null])

## The avalanche gains ground whenever the squad is held up. Being caught costs warriors but never the last three.
func _avalanche() -> void:
	if chase == INF or state != State.RUN: return
	# At a halt the mountain only trickles, but it does not wait forever either
	chase = minf(CHASE, chase + (0.6 if scroll > 1.0 else (-3.0 if halt.is_empty() else -0.6)) * DT)
	if chase > 0.0: return
	bites += 1
	chase = 8.0
	events.append(["avalanche", sx, 2.0, null])
	hurt(clampi(ceili(total() * 0.12), 0, maxi(0, total() - 3)))

## 1 for a squad as strong as expected, less for one that has fallen behind: it meets fewer enemies and weaker locks,
## so that one bad moment does not decide a long level. Help is for those who play: whoever never steers gets none.
func aid(might: float) -> float:
	return clampf(dps() / might, 0.1, 1.0) if might > 0.0 and _idle < DOZE else 1.0

## A squad far stronger than expected meets a slightly tougher stream, so that it never gets out of breath completely
func _pressure(might: float, power := 0.7) -> float:
	return pow(maxf(1.0, dps() / might / 1.1), power) if might > 0.0 else 1.0

## Stable number by which the view finds an object again
func uid() -> int:
	_uid += 1
	return _uid

func add_enemy(x: float, z: float, ty: int, hp := 1.0) -> void:
	if en >= MAX_ENEMIES: return
	ex[en] = x; ez[en] = z; epx[en] = x; epz[en] = z
	ehp[en] = E_HP[ty] * hp
	ety[en] = ty; eflash[en] = 0.0
	esize[en] = 1.0 + clampf(log(maxf(1.0, hp)) * 0.08, 0.0, 0.25)
	eoff[en] = rng.randf_range(-1.0, 1.0)
	en += 1

func _kill(i: int) -> void:
	en -= 1
	if i != en:
		ex[i] = ex[en]; ez[i] = ez[en]; epx[i] = epx[en]; epz[i] = epz[en]
		ehp[i] = ehp[en]; eoff[i] = eoff[en]; ety[i] = ety[en]; eflash[i] = eflash[en]; esize[i] = esize[en]

func _move_things(dz: float) -> void:
	for i in range(recruits.size() - 1, -1, -1):
		var r: Dictionary = recruits[i]
		if not r.free or r.z < 0.0: r.z += dz
		if r.free:
			# Freed warriors run to the squad, also from behind
			r.z = move_toward(r.z, 0.0, 9.0 * DT)
			r.x = move_toward(r.x, sx, 8.0 * DT)
		elif r.get("pen", 0) != 0:
			if r.z > 9.0: recruits.remove_at(i)
			continue
		if absf(r.z) < radius + 0.6 and absf(r.x - sx) < radius + 0.9 and state < State.WON:
			gain(r.cls, r.n)
			events.append(["recruit", r.x, r.z, r])
			recruits.remove_at(i)
		elif r.z > 9.0: recruits.remove_at(i)
	for i in range(walls.size() - 1, -1, -1):
		walls[i].z += dz
		if walls[i].z - walls[i].len > 9.0: walls.remove_at(i)
	for i in range(pickups.size() - 1, -1, -1):
		var c: Dictionary = pickups[i]
		c.z += dz if scroll > 1.0 else 3.0 * DT       # rolls towards a squad that holds its ground
		if absf(c.z) < radius + 0.5 and absf(c.x - sx) < radius + 0.7:
			coins += mul_coin
			events.append(["coin", c.x, c.z, null])
			pickups.remove_at(i)
		elif c.z > 9.0: pickups.remove_at(i)

	for a in [banners, decor]:
		for i in range(a.size() - 1, -1, -1):
			a[i].z += dz
			if a[i].has("flash"): a[i].flash = maxf(0.0, a[i].flash - DT * 4.0)
			elif a[i].z > 14.0: a.remove_at(i)
	for i in range(things.size() - 1, -1, -1):
		var t: Dictionary = things[i]
		t.z += _roll(t) if t.has("pace") else dz + t.get("walk", 0.0) * DT
		t.flash = maxf(0.0, t.flash - DT * 6.0)
		if t.get("vx", 0.0) != 0.0:
			t.x += t.vx * DT
			if absf(t.x) > 3.9: t.vx = -signf(t.x) * absf(t.vx)
		if t.get("rest", 0.0) > 0.0:
			t.rest -= DT
			if t.rest <= 0.0: t.hp = t.max
		if t.has("fuse"):
			t.fuse -= DT
			if t.fuse <= 0.0: t.hp = 0.0
		if t.kind == "barricade" and not wagon.is_empty() and t.z > wagon.z - 1.4 and absf(t.x - wagon.x) < t.w + 0.9:
			events.append(["chest_crash", t.x, t.z, null])
			_hit_wagon(3)
			things.remove_at(i)
			continue
		if t.kind == "ice": continue
		if t.kind == "vault" and t.z >= t.stop: t.hp = minf(t.hp, dps() * SIEGE)
		if t.kind == "portal" and t.z > -44.0 and t.z < -4.0 and state == State.RUN:
			t.wait -= DT
			if t.wait <= 0.0:
				t.wait = t.every
				add_enemy(t.x + rng.randf_range(-0.5, 0.5), t.z + 0.8, 0, t.get("foe", 1.0))
				events.append(["portal", t.x, t.z, null])
		# The warriors in front of an arch are met first
		var front: float = minf(8.0, t.count / 5.0) * RANK * 0.6 if t.kind == "arch" and t.count > 0 else 0.0
		if t.z + front > -radius - 0.5 and t.z < 0.8 and absf(t.x - sx) < grip(t) and state < State.WON:
			_touch(t)
			things.erase(t)
		elif t.z > 9.0 or t.z < -90.0: things.remove_at(i)

## Carts come closer at a speed of their own. After a halt they first hurry to the place where they should be by now.
func _roll(t: Dictionary) -> float:
	if t.has("eta"):
		t.eta -= DT
		var late: float = -t.eta * t.pace - t.z
		if late > 0.2: return minf(late, 26.0 * DT)
	if t.has("stop") and t.pace > 0.0: return clampf(t.stop - t.z, 0.0, t.pace * DT)
	return t.pace * DT

## How close the middle of the squad has to be to run into something. Less than its width, so that even a large one can choose a lane.
func grip(t: Dictionary) -> float:
	return t.w + minf(radius, 2.2) * 0.4

# --- Things to shoot at ------------------------------------------------------

## Runes glowing on a stone, 0 to 6. Fewer than three cost warriors, more bring some.
static func lit(t: Dictionary) -> int:
	return clampi(int(6.0 * (1.0 - t.hp / t.max) + 0.001), 0, 6)

func _hit_thing(t: Dictionary, dmg: float) -> void:
	var before := ceili(t.hp / t.max * 6.0)
	t.hp -= dmg
	t.flash = 1.0
	if t.kind in ["convoy", "vault"]:
		_open_cells(t)
		return
	if t.kind == "arch":
		_summon_in(t, dmg)
		return
	if t.hp > 0.0 and ceili(t.hp / t.max * 6.0) < before: events.append(["chip", t.x, t.z, t.kind])
	if t.hp <= 0.0 and t.kind == "rune": events.append(["rune_full", t.x, t.z, null])

## Every few hits one more warrior appears in the arch, without end, but each takes a little more than the one before.
## First the dead in there have to go.
func _summon_in(t: Dictionary, dmg: float) -> void:
	t.hp = t.max
	t.sum = t.get("sum", 0.0) + dmg
	while t.sum >= t.cost * (1.0 + 0.1 * maxi(0, t.count)):
		t.sum -= t.cost * (1.0 + 0.1 * maxi(0, t.count))
		t.count += 1
		events.append(["arch_turn" if t.count == 0 else "arch_in", t.x, t.z, t])

## The longer a prison wagon is under fire, the more of its cells burst. Each one pays at once.
func _open_cells(t: Dictionary) -> void:
	while t.left > clampi(ceili(t.hp / t.max * t.cells), 0, t.cells):
		t.left -= 1
		if t.gift == "weapon": _arm(t.x, t.z)
		else: _free(t.cls, t.n, t.x, t.z)
		events.append(["cell_open", t.x, t.z, t])

func _arm(x: float, z: float) -> void:
	weapon += 1
	events.append(["weapon", x, z, WEAPONS[mini(weapon, WEAPONS.size() - 1)]])

## Opens everything that was shot to pieces. Loops because pumpkins set each other off.
func _open_things() -> void:
	var again := true
	while again:
		again = false
		for t in things:
			if t.hp > 0.0 or t.kind in ["rune", "crystal"] or t.get("rest", 0.0) > 0.0: continue
			if t.has("again"): t.rest = t.again
			else: things.erase(t)
			_open(t)
			again = true
			break

func _open(t: Dictionary) -> void:
	events.append([t.kind + "_open", t.x, t.z, t])
	match t.kind:
		"cage":
			_free(t.cls, t.n, t.x, t.z)
			if t.has("line"): rescued += t.n
		"convoy": _open_cells(t)
		"chest":
			_arm(t.x, t.z)
			coins += 5.0 * mul_coin
		"gold": coins += t.n * mul_coin
		"vault":
			# The end of the great prison is the end of its guards
			_open_cells(t)
			for i in en: _damage(i, ehp[i])
		"fence":
			for r in recruits:
				if r.pen == t.pen: r.pen = 0; r.free = true
		"pumpkin": _explode(t.x, t.z, t.get("r", BLAST))
		"ice":
			# One gap is enough, the rest of the wall falls to pieces. Whoever is frozen in there stays behind.
			if t.get("n", 0) > 0: _free(t.cls, t.n, t.x, t.z)
			for i in en:
				if ez[i] < t.z and ez[i] > t.z - 3.0: _damage(i, ehp[i])
			for i in range(things.size() - 1, -1, -1):
				if things[i].kind == "ice" and things[i].wall == t.wall:
					events.append(["shatter", things[i].x, things[i].z, "ice"])
					things.remove_at(i)
		"bell":
			_throw_back(0.0)
		"portal":
			# Whoever closes it frees the mages who had to keep it open
			coins += 4.0 * mul_coin
			_free(t.get("cls", 2), t.get("n", 0), t.x, t.z)
		"altar":
			if t.gift == "weapon": _arm(t.x, t.z)
			else: _free(t.cls, t.n, t.x, t.z)
			for o in things:
				if o.kind == "altar" and o.pair == t.pair:
					events.append(["altar_out", o.x, o.z, null])
					things.erase(o)
					break

func _throw_back(dmg: float) -> void:
	for i in en:
		if ez[i] > -44.0 and ez[i] < 0.0:
			ez[i] = maxf(ez[i] - 9.0, -60.0)
			_damage(i, dmg)

func _free(cls: int, n: int, x: float, z: float) -> void:
	for k in n: recruits.append({"id": uid(), "x": x + (k - (n - 1) * 0.5) * 0.5, "z": z - (k % 2) * 0.5, "cls": cls, "n": 1, "pen": 0, "free": true})

const BLAST := 3.0

func _explode(x: float, z: float, reach := BLAST) -> void:
	for i in en:
		var dx := ex[i] - x
		var dz := ez[i] - z
		if dx * dx + dz * dz < reach * reach:
			# Fells everything but the heavy ones
			var heavy := ety[i] == 1
			if ehp[i] > 0.0 and not heavy: blasted += 1
			_damage(i, ehp[i] * 0.7 if heavy else ehp[i])
	for o in things:
		if o.kind in ["rune", "crystal", "ice"] or Vector2(o.x - x, o.z - z).length() > reach: continue
		# Pumpkins go off one after another, so that a chain can be watched running
		if o.kind == "pumpkin": o.fuse = minf(o.get("fuse", INF), 0.13)
		elif o.kind == "arch": _summon_in(o, o.cost * 4.0)
		else: o.hp -= o.max * (0.08 if o.kind == "vault" else 0.4)

## The squad runs into something that is still standing
func _touch(t: Dictionary) -> void:
	match t.kind:
		"rune":
			var k := lit(t)
			var change: int = [-2, -2, -1, 2, 3, 4, 6][k] * t.n
			events.append(["rune_good" if change > 0 else "rune_bad", t.x, t.z, change])
			if change > 0: gain(Cls.ARCHER, change)
			else: hurt(mini(-change, total() - 1))
		"arch":
			if t.count > 0: gain(t.cls, t.count)
			else: hurt(mini(-t.count, total() - 1))
			events.append(["arch_good" if t.count > 0 else "arch_bad", t.x, t.z, t.count])
		"pumpkin":
			_open(t)
			hurt(maxi(2, total() / 8))
		"barricade":
			events.append(["chest_crash", t.x, t.z, null])
			hurt(maxi(2, total() / 10))
		"fence", "portal":
			events.append(["chest_crash", t.x, t.z, null])
			for r in recruits:
				if r.pen == t.get("pen", -1): r.pen = 0; r.free = true
			hurt(maxi(2, total() / 6))
		_:
			var hard: bool = t.kind in BOXES and t.get("might", 0.0) > 0.0
			events.append(["chest_crash" if hard else "shatter", t.x, t.z, t.kind])
			if hard: hurt(maxi(1, total() / 20))

# --- Squad -----------------------------------------------------------------

func gain(cls: int, n: int) -> void:
	if cls == Cls.KNIGHT and count[1] == 0: guard = GUARD
	count[cls] += n
	joined += n
	peak = maxi(peak, total())
	_reform()

## Enemies that reach the squad or slip past cost a warrior each. But a stream that breaks through
## takes only a small share of the squad per second, so that there is time to get back in front of it.
func _pay(n: int) -> void:
	if _toll < 1.0: return
	n = mini(n, int(_toll))
	_toll -= n
	hurt(n)

## At the start the last three cannot fall. A halt ends that, otherwise it could go on forever.
func _graced() -> bool:
	return travelled < level.grace and halt.is_empty()

func hurt(points: int) -> void:
	if state == State.WON or state == State.LOST: return
	if _graced(): points = clampi(total() - 3, 0, points)
	if time < relief + 3.0: points = mini(points, total() - 1)       # the reinforcements have to arrive first
	var before := total()
	for k in points:
		if count[1] > 0:
			guard -= 1
			if guard <= 0:
				count[1] -= 1
				guard = GUARD
		elif count[0] > 0: count[0] -= 1
		elif count[2] > 0: count[2] -= 1
	if total() < before:
		fallen += before - total()
		events.append(["loss", sx, 0.0, before - total()])
		_reform()
	if total() <= 2 and reliefs > 0 and time > relief + RELIEF and _idle < DOZE and state == State.RUN and not _graced(): _rescue()
	if total() <= 0:
		state = State.LOST
		events.append(["lost", sx, 0.0, null])

## When only two are left, the horde is thrown back and fresh warriors come running from behind, but not again right away.
## The victory stays within reach, but the stars for it are probably gone.
func _rescue() -> void:
	relief = time
	reliefs -= 1
	if total() == 0:
		count[0] = 1
		_reform()
	_throw_back(1.0)
	_free(Cls.ARCHER, 8 + peak / 4, sx, 8.0)
	events.append(["rescue", sx, 2.0, null])

func _reform() -> void:
	var n := mini(total(), MAX_SHOWN)
	# Large squads stand closer together, so that they still have to choose a lane
	var gap := SPACING * pow(minf(1.0, 36.0 / maxf(1, n)), 0.3)
	radius = maxf(0.4, gap * sqrt(n))
	var pts := []
	for k in n:
		var r := gap * sqrt(k + 0.3) if n > 1 else 0.0
		pts.append(Vector2(cos(k * 2.39996) * r, sin(k * 2.39996) * r))
	pts.sort_custom(func(a, b): return a.y < b.y)
	# Only MAX_SHOWN are drawn; every class keeps its share
	var share := n / float(maxi(1, total()))
	var knights := ceili(count[1] * share)
	var mages := ceili(count[2] * share)
	slot_x.resize(n); slot_z.resize(n); slot_cls.resize(n)
	for k in n:
		slot_x[k] = pts[k].x; slot_z[k] = pts[k].y
		slot_cls[k] = 1 if k < knights else (0 if k < n - mages else 2)

func _move_squad() -> void:
	if state == State.LOST: return
	var lim := HALF - minf(radius, 2.2) * 0.75
	var goal := clampf(target_x, -lim, lim)
	sx += clampf(goal - sx, -15.0 * DT, 15.0 * DT)
	_idle += DT if halt.is_empty() else DT * 0.5       # holding a spot is part of a halt
	if absf(sx - _spot) > 0.4: _spot = sx; _idle = 0.0
	var m := clampf(radius * 0.85, 0.4, 1.9)
	for w in walls:
		if w.z > -m and w.z - w.len < m and sx > w.x0 - m and sx < w.x1 + m:
			var left: float = w.x0 - m
			var right: float = w.x1 + m
			if left < -HALF: sx = right
			elif right > HALF: sx = left
			else: sx = left if sx < (left + right) * 0.5 else right

func _fire() -> void:
	var a := arms()
	for c in 3:
		if count[c] == 0: continue
		acc[c] += count[c] * RATE[c] * mul_rate * a[0] * DT
		var k := int(acc[c])
		if k == 0: continue
		acc[c] -= k
		var shots := mini(k, 5 if c == 0 else 2)
		for s in shots:
			var o := rng.randi() % slot_x.size()
			for tries in 6:
				if slot_cls[o] == c: break
				o = rng.randi() % slot_x.size()
			var dmg: float = DAMAGE[c] * mul_damage * a[1] * k / float(shots)
			var pierce: int = (1 if c == 1 else 0) + (a[2] if c != 2 else 0)
			_shoot(sx + slot_x[o] * 0.9, slot_z[o] - 0.5, 0.0, dmg, c, pierce)
			# Side shots thin out what comes on the lanes next to the squad
			if a[3] > 0 and c == 0 and s == 0:
				for side: float in [-1.0, 1.0]: _shoot(sx + slot_x[o] * 0.9, slot_z[o] - 0.5, side * rng.randf_range(2.0, 7.0), dmg * shots * 0.13, c, pierce)
		events.append(["shot", sx, 0.0, c])

func _shoot(x: float, z: float, vx: float, dmg: float, cls: int, pierce: int) -> void:
	if bn >= 512: return
	bx[bn] = x; bz[bn] = z; bpz[bn] = z; bvx[bn] = vx
	bdmg[bn] = dmg; bkind[bn] = cls; bpierce[bn] = pierce; bfan[bn] = 0
	bn += 1

# --- Enemies ----------------------------------------------------------------

func _move_enemies() -> void:
	var reach := radius + 0.3
	var push: float = (3.0 if state == State.BOSS else 0.0) if halt.is_empty() else halt.push
	var dams := things.filter(func(t): return t.kind == "ice").map(func(t): return t.z)
	var carts := things.filter(func(t): return t.has("pace"))
	var i := 0
	while i < en:
		var ty := ety[i]
		var z := ez[i]
		var x := ex[i]
		epx[i] = x; epz[i] = z
		if eflash[i] > 0.0: eflash[i] = maxf(0.0, eflash[i] - DT * 7.0)
		z += (scroll + E_SPEED[ty] + push) * DT
		# From afar enemies keep to the stream. Close to the squad they break ranks and run straight at it.
		if z > -RUSH and state < State.WON:
			var want := _prey(x, z, eoff[i])
			if not is_nan(want):
				if ty == 1 and scroll < 1.0 and epz[i] < -STAND + 1.0:
					# They creep closer, so that nobody stands behind a wall for ever
					var spot := maxf(epz[i] + 0.35 * DT, -STAND - (eoff[i] + 1.0) * 1.2)
					if z > spot:
						z = spot
						# In turn, so that they do not all throw at once
						var beat := fmod(time + (eoff[i] + 1.0) * THROW * 0.5, THROW)
						if beat < DT:
							events.append(["throw", x, z, sx])
							_pay(1)
						want = x
				x += clampf((want - x) / maxf(0.15, -z / (scroll + E_SPEED[ty] + push)), -SWERVE, SWERVE) * DT
				z = minf(z, 0.0)
		# Walls push them aside, and carts, which they walk around
		for t in carts:
			if z > t.z - 3.0 and z < t.z + 0.9 and absf(x - t.x) < t.w + 0.3: x = clampf(x + (8.0 if x > t.x else -8.0) * DT, -4.5, 4.5)
		for w in walls:
			if z > w.z - w.len - 2.5 and z < w.z and x > w.x0 - 0.3 and x < w.x1 + 0.3:
				var right: bool = x > (w.x0 + w.x1) * 0.5
				if w.x0 < -HALF: right = true
				elif w.x1 > HALF: right = false
				x += (9.0 if right else -9.0) * DT
		# Ice holds back the horde as well: it gathers behind the wall
		for d: float in dams:
			if epz[i] < d: z = minf(z, maxf(epz[i], d - 1.0 - (eoff[i] + 1.0) * 3.5))
		ex[i] = x; ez[i] = z
		if not wagon.is_empty() and absf(z - wagon.z) < 1.2 and absf(x - wagon.x) < 1.15 and state < State.WON:
			events.append(["clash", x, z, ty])
			_hit_wagon(E_HIT[ty])
			_kill(i)
			kills += 1
			continue
		if z > -reach - 0.4 and z < reach + 0.4 and state != State.LOST:
			var dx := x - sx
			if dx * dx + z * z < (reach + 0.2) * (reach + 0.2):
				events.append(["clash", x, z, ty])
				slipped += 1
				_kill(i)
				kills += 1
				_pay(E_HIT[ty])
				continue
		# Enemies that slip past cost as much as a clash
		if z > reach + 0.4:
			if state != State.LOST:
				events.append(["leak", x, z, ty])
				slipped += 1
				if not halt.is_empty(): _tear_banner(x, E_HIT[ty])
				_pay(E_HIT[ty])
			_kill(i)
			continue
		i += 1

## Where an enemy close to the squad runs. NAN: straight on, because it is after something else: whoever is on the
## wagon's lane attacks the wagon (the others run around it), and in a siege those far off to the side head for the banners behind the squad.
func _prey(x: float, z: float, off: float) -> float:
	if not wagon.is_empty() and z < wagon.z + 1.2 and absf(x - wagon.x) < 1.8: return NAN if absf(x - wagon.x) < 1.0 else wagon.x + 2.4 * signf(x - wagon.x)
	if not banners.is_empty() and not halt.is_empty() and absf(x - sx) > radius + 0.3: return NAN
	return sx + off * radius * 0.6

func _build_grid() -> void:
	_head.fill(-1)
	for i in en:
		var r := int(-ez[i])
		if ez[i] > 0.0 or r >= ROWS: continue
		var c := clampi(int((ex[i] + 5.0) * 2.0), 0, COLS - 1)
		var k := r * COLS + c
		_link[i] = _head[k]
		_head[k] = i

func _find_enemy(x: float, z: float) -> int:
	var r := int(-z)
	if r < 0 or r >= ROWS: return -1
	var c := clampi(int((x + 5.0) * 2.0), 0, COLS - 1)
	for cc in range(maxi(0, c - 1), mini(COLS, c + 2)):
		var i := _head[r * COLS + cc]
		while i >= 0:
			if ehp[i] > 0.0 and absf(ex[i] - x) < E_RADIUS[ety[i]]: return i
			i = _link[i]
	return -1

func _damage(i: int, dmg: float) -> void:
	ehp[i] -= dmg
	eflash[i] = 1.0

func _move_bullets() -> void:
	var fire: float = arms()[4]
	var i := 0
	while i < bn:
		var z := bz[i]
		bpz[i] = z
		var nz: float = z - SPEED[bkind[i]] * DT
		var dead := nz < -level.reach
		var x := bx[i] + bvx[i] * DT
		bx[i] = x
		if absf(x) > 5.0: dead = true
		for w in walls:
			if x > w.x0 and x < w.x1 and nz < w.z and z > w.z - w.len:
				dead = true
		if not dead:
			for t in things:
				if t.hp <= 0.0 or t.get("rest", 0.0) > 0.0 or absf(t.x - x) > t.w or nz > t.z + 0.4 or z < t.z - 0.4: continue
				if t.kind == "crystal":
					if bfan[i] == 0: _fan(i, t)
					continue
				_hit_thing(t, bdmg[i])
				dead = true
				break
		if not dead and not boss.is_empty() and boss.hp > 0.0 and absf(boss.x - x) < 1.5 and nz < boss.z + 0.8:
			_hit_boss(bdmg[i], x)
			dead = true
		if not dead:
			# Check every grid row passed in this tick
			var r := int(-z)
			var r1 := int(-nz)
			while r <= r1:
				var e := _find_enemy(x, -float(r) - 0.01)
				if e < 0:
					r += 1
					continue
				if bkind[i] == Cls.MAGE:
					_burst(ex[e], ez[e], bdmg[i])
					dead = true
					break
				# Whatever force is left after an enemy has fallen carries on to the next one
				var left := bdmg[i] - ehp[e]
				if fire > 0.0: _scorch(ex[e], ez[e], bdmg[i] * 0.3, fire)
				_damage(e, bdmg[i])
				if bpierce[i] > 0:
					bpierce[i] -= 1
					r += 1
				elif left > 0.2: bdmg[i] = left
				else:
					dead = true
					break
		if dead:
			bn -= 1
			if i != bn:
				bx[i] = bx[bn]; bz[i] = bz[bn]; bpz[i] = bpz[bn]
				bvx[i] = bvx[bn]; bfan[i] = bfan[bn]
				bdmg[i] = bdmg[bn]; bkind[i] = bkind[bn]; bpierce[i] = bpierce[bn]
			continue
		bz[i] = nz
		i += 1
	# Remove fallen enemies only now so that the grid stays valid
	i = 0
	while i < en:
		if ehp[i] <= 0.0:
			events.append(["kill", ex[i], ez[i], ety[i]])
			kills += 1
			if state != State.BOSS and rng.randf() < (0.2 if ety[i] == 1 else 0.015):
				pickups.append({"x": ex[i], "z": ez[i]})
			_kill(i)
		else: i += 1

## A crystal turns one projectile into three
func _fan(i: int, t: Dictionary) -> void:
	bfan[i] = 1
	t.flash = 1.0
	for s: float in [-1.0, 1.0]:
		if bn >= 512: return
		bx[bn] = bx[i]; bz[bn] = bz[i]; bpz[bn] = bz[i]; bdmg[bn] = bdmg[i] * 0.8
		bkind[bn] = bkind[i]; bpierce[bn] = bpierce[i]; bfan[bn] = 1
		bvx[bn] = s * rng.randf_range(2.0, 7.0)
		bn += 1

func _burst(x: float, z: float, dmg: float) -> void:
	events.append(["burst", x, z, null])
	_scorch(x, z, dmg * 0.7, 1.25)

## Damage to everyone within reach (at most 2 m)
func _scorch(x: float, z: float, dmg: float, reach: float) -> void:
	var c := clampi(int((x + 5.0) * 2.0), 0, COLS - 1)
	var w := ceili(reach * 2.0)
	for r in range(maxi(0, int(-z - reach)), mini(ROWS, int(-z + reach) + 1)):
		for cc in range(maxi(0, c - w), mini(COLS, c + w + 1)):
			var i := _head[r * COLS + cc]
			while i >= 0:
				var dx := ex[i] - x
				var dz := ez[i] - z
				if dx * dx + dz * dz < reach * reach: _damage(i, dmg)
				i = _link[i]

# --- Boss ------------------------------------------------------------------

func _enter_boss() -> void:
	if level.boss_name == "":
		_win()
		return
	state = State.BOSS
	# The track stands still from here on, so everything left has to appear now
	_spawn(INF)
	# Right behind the great horde
	var z := -46.0
	for i in en: z = minf(z, ez[i] - 3.5)
	boss = {"x": 0.0, "z": z, "px": 0.0, "pz": z, "hp": level.boss_hp, "max": level.boss_hp,
		"flash": 0.0, "anim": "walk", "anim_t": 0.0, "wait": 1.6, "n": 0}
	events.append(["boss", 0.0, z, level.boss_name])

func _set_boss_anim(a: String) -> void:
	boss.anim = a
	boss.anim_t = 0.0

func _hit_boss(dmg: float, x: float) -> void:
	boss.hp -= dmg
	boss.flash = 1.0
	events.append(["boss_hit", x, boss.z + 0.6, null])
	if boss.hp <= 0.0:
		_win()
		_set_boss_anim("death")
		events.append(["boss_dead", boss.x, boss.z, null])
		for i in en: events.append(["kill", ex[i], ez[i], ety[i]])
		en = 0

func _win() -> void:
	state = State.WON
	hazards.clear()
	coins += level.reward * mul_coin

func _boss() -> void:
	boss.px = boss.x; boss.pz = boss.z
	boss.flash = maxf(0.0, boss.flash - DT * 7.0)
	boss.anim_t += DT
	if boss.z < -19.0:
		boss.z += (E_SPEED[0] if en > 12 else 9.0) * DT
		if boss.z >= -19.0:
			# A duel of about the same length for everybody
			var now := clampf(level.boss_hp, dps() * 5.0, dps() * 8.0)
			boss.hp *= now / boss.max
			boss.max = now
		return
	boss.z += 0.18 * DT          # advances slowly: time pressure
	if boss.z > -radius - 1.5:
		hurt(9999)
		return
	boss.wait -= DT
	if boss.anim in ["slam", "cast", "taunt"]:
		if boss.anim_t > 1.6: _set_boss_anim("walk")
	if boss.wait > 0.0: return
	boss.n += 1
	var rage: float = 1.0 - boss.hp / boss.max
	var calm := level.boss_calm
	boss.wait = (3.4 - 1.2 * rage) * calm
	# The king commands every kind of magic met on the way, one after another
	match boss.n % 4:
		1:
			# Fissure along the track, doubled below half health
			_set_boss_anim("slam")
			hazards.append({"id": uid(), "kind": 1, "x": sx, "z": 0.0, "r": 1.25, "t": 1.35 * calm, "max": 1.35 * calm})
			if rage > 0.5: hazards.append({"id": uid(), "kind": 1, "x": clampf(sx + (3.4 if sx < 0 else -3.4), -4, 4), "z": 0.0, "r": 1.0, "t": 1.8 * calm, "max": 1.8 * calm})
		2:
			# Hex circles that strike one after another
			_set_boss_anim("cast")
			for k in 2 + (1 if rage > 0.5 else 0):
				var x := sx if k == 0 else rng.randf_range(-3.6, 3.6)
				hazards.append({"id": uid(), "kind": 0, "x": x, "z": 0.0, "r": 1.5, "t": (1.3 + k * 0.45) * calm, "max": (1.3 + k * 0.45) * calm})
		3:
			# Ice across the whole track except for one gap
			_set_boss_anim("slam")
			var gap := rng.randi() % 3
			for k in 3:
				if k != gap: hazards.append({"id": uid(), "kind": 1, "x": (k - 1) * 3.1, "z": 0.0, "r": 1.5, "t": 1.7 * calm, "max": 1.7 * calm})
		0:
			_set_boss_anim("cast")
			_summon(26 + int(26 * rage))
	events.append(["warn", sx, 0.0, null])

func _summon(n: int) -> void:
	for k in n:
		add_enemy(clampf(boss.x + rng.randf_range(-2.0, 2.0), -4.3, 4.3), boss.z + rng.randf_range(-4.0, 1.5), 0, maxf(1.0, dps() * 0.02))

func _hazards() -> void:
	for i in range(hazards.size() - 1, -1, -1):
		var h: Dictionary = hazards[i]
		h.t -= DT
		if h.t > 0.0: continue
		hazards.remove_at(i)
		events.append(["blast", h.x, h.z, h.kind])
		var gap: float = absf(h.x - sx) - h.r
		if gap < radius * 0.7:
			# The deeper the squad stands inside the area, the more fall
			var share := clampf((radius * 0.7 - gap) / (radius * 1.4), 0.1, 1.0)
			hurt(maxi(2, ceili(total() * 0.45 * share)))
