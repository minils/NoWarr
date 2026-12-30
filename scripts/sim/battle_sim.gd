class_name BattleSim
extends RefCounted
## Complete game logic of a battle, without graphics. Fixed 30 Hz tick.
## Coordinates: x across, z runs towards the squad (squad at z = 0, enemies at z < 0).

const DT := 1.0 / 30.0
const HALF := 4.6
const VIEW := 58.0
const RANGE := 34.0
const SCROLL := 4.6
const MAX_ENEMIES := 600
const MAX_SHOWN := 90
const SPACING := 0.37

enum Cls { ARCHER, KNIGHT, MAGE }
enum State { RUN, BOSS, WON, LOST }

const RATE := [2.6, 1.1, 0.9]      ## shots per second
const DAMAGE := [1.0, 1.6, 1.8]
const GUARD := 3                   ## hits a knight can take
const SPEED := [28.0, 20.0, 18.0]
const E_HP := [1.0, 7.0, 0.8]
const E_SPEED := [1.3, 0.9, 4.2]
const E_HIT := [1, 3, 1]
const E_RADIUS := [0.42, 0.62, 0.42]
const WEAPONS := ["Bolts", "Rapid fire", "Piercing", "Rune bolts", "Master runes"]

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

# Projectiles
var bn := 0
var bx := PackedFloat32Array(); var bz := PackedFloat32Array(); var bpz := PackedFloat32Array()
var bvx := PackedFloat32Array(); var bfan := PackedInt32Array()
var bdmg := PackedFloat32Array(); var bkind := PackedInt32Array(); var bpierce := PackedInt32Array()

var recruits: Array = []
var chests: Array = []
var things: Array = []             ## everything else that reacts to shots, see LevelData.SECTIONS
var walls: Array = []
var pickups: Array = []
var hazards: Array = []
var boss: Dictionary = {}

var _uid := 0
var _queue: Array
var _next := 0
const COLS := 20
const ROWS := 64
var _head := PackedInt32Array()
var _link := PackedInt32Array()

func _init(lv: LevelData, up: Dictionary = {}) -> void:
	level = lv
	rng.seed = lv.level_seed * 7919 + 13
	length = lv.length()
	_queue = lv.build_events()
	count = [1 + int(up.get("start", 0)), 0, 0]
	mul_damage = 1.0 + 0.10 * int(up.get("damage", 0))
	mul_rate = 1.0 + 0.06 * int(up.get("rate", 0))
	mul_coin = 1.0 + 0.15 * int(up.get("coin", 0))
	for a in [ex, ez, epx, epz, ehp, eoff, eflash]: a.resize(MAX_ENEMIES)
	ety.resize(MAX_ENEMIES)
	_link.resize(MAX_ENEMIES)
	_head.resize(COLS * ROWS)
	for a in [bx, bz, bpz, bdmg, bvx]: a.resize(512)
	bfan.resize(512)
	bkind.resize(512); bpierce.resize(512)
	_reform()

func total() -> int:
	return count[0] + count[1] + count[2]

## Theoretical damage per second, for display and balancing
func dps() -> float:
	var d := 0.0
	for c in 3: d += count[c] * RATE[c] * DAMAGE[c]
	return d * mul_rate * mul_damage * (1.4 if weapon >= 1 else 1.0) * (1.6 if weapon >= 3 else 1.0) * (1.0 + 0.3 * maxi(0, weapon - 3))

func progress() -> float:
	return clampf(travelled / length, 0.0, 1.0)

func step() -> void:
	time += DT
	psx = sx
	if state == State.WON or state == State.LOST:
		end_time += DT
	var scroll := SCROLL if state == State.RUN else 0.0
	travelled += scroll * DT
	_spawn()
	_move_squad()
	if state != State.LOST and state != State.WON: _fire()
	_move_things(scroll * DT)
	_move_enemies(scroll)
	_build_grid()
	_move_bullets()
	_open_things()
	if state == State.BOSS: _boss()
	_hazards()
	if state == State.RUN and travelled >= length: _enter_boss()

# --- Track ---------------------------------------------------------------

func _spawn(view := VIEW) -> void:
	while _next < _queue.size() and _queue[_next].d - travelled < view:
		var q: Dictionary = _queue[_next]
		_next += 1
		var z: float = -(q.d - travelled)
		var help := aid(q.get("might", 0.0))
		match q.t:
			"enemy":
				if help > 0.99 or rng.randf() < maxf(help, 0.4): add_enemy(q.x, z, q.ty, q.hp)
			"recruit": recruits.append({"id": uid(), "x": q.x, "z": z, "cls": q.cls, "n": q.n, "pen": q.get("pen", 0), "free": false})
			"thing": things.append(q.merged({"id": uid(), "z": z, "hp": q.hp * help, "max": q.hp * help, "flash": 0.0, "wait": 0.5}, true))
			"chest": chests.append({"id": uid(), "x": q.x, "z": z, "hp": q.hp * help, "max": q.hp * help, "flash": 0.0})
			"wall": walls.append({"id": uid(), "x0": q.x0, "x1": q.x1, "z": z, "len": q.len})
			"coin": pickups.append({"x": q.x, "z": z})

## 1 for a squad as strong as expected, less for one that has fallen behind: it meets fewer enemies and weaker locks,
## so that one bad moment does not decide a long level
func aid(might: float) -> float:
	return clampf(dps() / might, 0.25, 1.0) if might > 0.0 else 1.0

## Stable number by which the view finds an object again
func uid() -> int:
	_uid += 1
	return _uid

func add_enemy(x: float, z: float, ty: int, hp := 1.0) -> void:
	if en >= MAX_ENEMIES: return
	ex[en] = x; ez[en] = z; epx[en] = x; epz[en] = z
	ehp[en] = E_HP[ty] * hp
	ety[en] = ty; eflash[en] = 0.0
	eoff[en] = rng.randf_range(-1.0, 1.0)
	en += 1

func _kill(i: int) -> void:
	en -= 1
	if i != en:
		ex[i] = ex[en]; ez[i] = ez[en]; epx[i] = epx[en]; epz[i] = epz[en]
		ehp[i] = ehp[en]; eoff[i] = eoff[en]; ety[i] = ety[en]; eflash[i] = eflash[en]

func _move_things(dz: float) -> void:
	for i in range(recruits.size() - 1, -1, -1):
		var r: Dictionary = recruits[i]
		r.z += dz
		if r.get("free", false):
			# Freed warriors run to the squad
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
	for i in range(chests.size() - 1, -1, -1):
		var c: Dictionary = chests[i]
		c.z += dz
		c.flash = maxf(0.0, c.flash - DT * 6.0)
		if c.z > -radius - 0.6 and c.z < 0.8 and absf(c.x - sx) < radius + 0.9:
			events.append(["chest_crash", c.x, c.z, null])
			chests.remove_at(i)
			hurt(maxi(3, total() / 5))
		elif c.z > 9.0: chests.remove_at(i)
	for i in range(walls.size() - 1, -1, -1):
		walls[i].z += dz
		if walls[i].z - walls[i].len > 9.0: walls.remove_at(i)
	for i in range(pickups.size() - 1, -1, -1):
		var c: Dictionary = pickups[i]
		c.z += dz
		if absf(c.z) < radius + 0.5 and absf(c.x - sx) < radius + 0.7:
			coins += mul_coin
			events.append(["coin", c.x, c.z, null])
			pickups.remove_at(i)
		elif c.z > 9.0: pickups.remove_at(i)

	for i in range(things.size() - 1, -1, -1):
		var t: Dictionary = things[i]
		t.z += dz
		t.flash = maxf(0.0, t.flash - DT * 6.0)
		if t.kind == "portal" and t.z > -44.0 and t.z < -4.0 and state == State.RUN:
			t.wait -= DT
			if t.wait <= 0.0:
				t.wait = t.every
				add_enemy(t.x + rng.randf_range(-0.5, 0.5), t.z + 0.8, 0, level.enemy_hp)
				events.append(["portal", t.x, t.z, null])
		if t.z > -radius - 0.5 and t.z < 0.8 and absf(t.x - sx) < radius * 0.9 + t.w and state < State.WON:
			_touch(t)
			things.erase(t)
		elif t.z > 9.0: things.remove_at(i)

# --- Things to shoot at ------------------------------------------------------

## Runes glowing on a stone, 0 to 6. Fewer than three cost warriors, more bring some.
static func lit(t: Dictionary) -> int:
	return clampi(int(6.0 * (1.0 - t.hp / t.max) + 0.001), 0, 6)

func _hit_thing(t: Dictionary, dmg: float) -> void:
	var before := ceili(t.hp / t.max * 6.0)
	t.hp -= dmg
	t.flash = 1.0
	if t.hp > 0.0 and ceili(t.hp / t.max * 6.0) < before: events.append(["chip", t.x, t.z, t.kind])
	if t.hp <= 0.0 and t.kind == "rune": events.append(["rune_full", t.x, t.z, null])

## Opens everything that was shot to pieces. Loops because pumpkins set each other off.
func _open_things() -> void:
	var again := true
	while again:
		again = false
		for t in things:
			if t.hp > 0.0 or t.kind in ["rune", "crystal"]: continue
			things.erase(t)
			_open(t)
			again = true
			break

func _open(t: Dictionary) -> void:
	events.append([t.kind + "_open", t.x, t.z, t])
	match t.kind:
		"cage": _free(t.cls, t.n, t.x, t.z)
		"fence":
			for r in recruits:
				if r.pen == t.pen: r.pen = 0; r.free = true
		"pumpkin": _explode(t.x, t.z)
		"bell":
			for i in en:
				if ez[i] > -44.0 and ez[i] < 0.0:
					ez[i] = maxf(ez[i] - 9.0, -60.0)
					_damage(i, 0.5)
		"portal": coins += 4.0 * mul_coin
		"altar":
			if t.gift == "weapon": weapon += 1
			else: _free(t.cls, t.n, t.x, t.z)
			for o in things:
				if o.kind == "altar" and o.pair == t.pair:
					events.append(["altar_out", o.x, o.z, null])
					things.erase(o)
					break

func _free(cls: int, n: int, x: float, z: float) -> void:
	for k in n: recruits.append({"id": uid(), "x": x + (k - (n - 1) * 0.5) * 0.5, "z": z - (k % 2) * 0.5, "cls": cls, "n": 1, "pen": 0, "free": true})

func _explode(x: float, z: float) -> void:
	for i in en:
		var dx := ex[i] - x
		var dz := ez[i] - z
		if dx * dx + dz * dz < 9.0: _damage(i, 9.0 * level.enemy_hp)
	for o in things:
		if o.kind != "rune" and o.kind != "crystal" and Vector2(o.x - x, o.z - z).length() < 3.0: o.hp -= 9.0 * level.enemy_hp

## The squad runs into something that is still standing
func _touch(t: Dictionary) -> void:
	match t.kind:
		"rune":
			var k := lit(t)
			var change: int = [-3, -2, -1, 1, 2, 3, 4][k] * t.n
			events.append(["rune_good" if change > 0 else "rune_bad", t.x, t.z, change])
			if change > 0: gain(Cls.ARCHER, change)
			else: hurt(mini(-change, total() - 1))
		"pumpkin":
			_open(t)
			hurt(maxi(2, total() / 6))
		"fence", "portal":
			events.append(["chest_crash", t.x, t.z, null])
			for r in recruits:
				if r.pen == t.get("pen", -1): r.pen = 0; r.free = true
			hurt(maxi(4, total() / 4))
		_: events.append(["shatter", t.x, t.z, t.kind])

# --- Squad -----------------------------------------------------------------

func gain(cls: int, n: int) -> void:
	if cls == Cls.KNIGHT and count[1] == 0: guard = GUARD
	count[cls] += n
	peak = maxi(peak, total())
	_reform()

func hurt(points: int) -> void:
	if state == State.WON or state == State.LOST: return
	if travelled < level.grace: points = clampi(total() - 3, 0, points)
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
		events.append(["loss", sx, 0.0, before - total()])
		_reform()
	if total() <= 0:
		state = State.LOST
		events.append(["lost", sx, 0.0, null])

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
	var m := clampf(radius * 0.85, 0.4, 1.9)
	for w in walls:
		if w.z > -m and w.z - w.len < m and sx > w.x0 - m and sx < w.x1 + m:
			var left: float = w.x0 - m
			var right: float = w.x1 + m
			if left < -HALF: sx = right
			elif right > HALF: sx = left
			else: sx = left if sx < (left + right) * 0.5 else right

func _fire() -> void:
	var rate := mul_rate * (1.4 if weapon >= 1 else 1.0)
	var dmg := mul_damage * (1.6 if weapon >= 3 else 1.0) * (1.0 + 0.3 * maxi(0, weapon - 3))
	for c in 3:
		if count[c] == 0: continue
		acc[c] += count[c] * RATE[c] * rate * DT
		var k := int(acc[c])
		if k == 0: continue
		acc[c] -= k
		var shots := mini(k, 5 if c == 0 else 2)
		for s in shots:
			if bn >= 512: return
			var o := rng.randi() % slot_x.size()
			for tries in 6:
				if slot_cls[o] == c: break
				o = rng.randi() % slot_x.size()
			bx[bn] = sx + slot_x[o] * 0.9
			bz[bn] = slot_z[o] - 0.5; bpz[bn] = bz[bn]
			bdmg[bn] = DAMAGE[c] * dmg * k / float(shots)
			bkind[bn] = c; bvx[bn] = 0.0; bfan[bn] = 0
			bpierce[bn] = (1 if c == 1 else 0) + (1 if weapon >= 2 and c != 2 else 0)
			bn += 1
		events.append(["shot", sx, 0.0, c])

# --- Enemies ----------------------------------------------------------------

func _move_enemies(scroll: float) -> void:
	var reach := radius + 0.3
	var i := 0
	while i < en:
		var ty := ety[i]
		var z := ez[i]
		var x := ex[i]
		epx[i] = x; epz[i] = z
		if eflash[i] > 0.0: eflash[i] = maxf(0.0, eflash[i] - DT * 7.0)
		z += (scroll + E_SPEED[ty]) * DT
		# Enemies keep their lane and never follow the squad: choosing the lane is the point of the game.
		# Only walls push them aside.
		for w in walls:
			if z > w.z - w.len - 2.5 and z < w.z and x > w.x0 - 0.3 and x < w.x1 + 0.3:
				var right: bool = x > (w.x0 + w.x1) * 0.5
				if w.x0 < -HALF: right = true
				elif w.x1 > HALF: right = false
				x += (9.0 if right else -9.0) * DT
		ex[i] = x; ez[i] = z
		if z > -reach - 0.4 and z < reach + 0.4 and state != State.LOST:
			var dx := x - sx
			if dx * dx + z * z < (reach + 0.2) * (reach + 0.2):
				events.append(["clash", x, z, ty])
				_kill(i)
				kills += 1
				hurt(E_HIT[ty])
				continue
		# Enemies that slip past cost as much as a clash
		if z > reach + 0.4:
			if state != State.LOST:
				events.append(["leak", x, z, ty])
				hurt(E_HIT[ty])
			_kill(i)
			continue
		i += 1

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
	var i := 0
	while i < bn:
		var z := bz[i]
		bpz[i] = z
		var nz: float = z - SPEED[bkind[i]] * DT
		var dead := nz < -RANGE
		var x := bx[i] + bvx[i] * DT
		bx[i] = x
		if absf(x) > 5.0: dead = true
		for w in walls:
			if x > w.x0 and x < w.x1 and nz < w.z and z > w.z - w.len:
				dead = true
		if not dead:
			for c in chests:
				if absf(c.x - x) < 0.95 and nz < c.z + 0.6 and z > c.z - 0.6:
					_hit_chest(c, bdmg[i])
					dead = true
					break
		if not dead:
			for t in things:
				if t.hp <= 0.0 or absf(t.x - x) > t.w or nz > t.z + 0.4 or z < t.z - 0.4: continue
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
				if e >= 0:
					if bkind[i] == Cls.MAGE:
						_burst(ex[e], ez[e], bdmg[i])
						dead = true
					else:
						_damage(e, bdmg[i])
						bpierce[i] -= 1
						if bpierce[i] < 0: dead = true
					if dead: break
				r += 1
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
			if state != State.BOSS and rng.randf() < (0.35 if ety[i] == 1 else 0.06):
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
	for i in en:
		var dx := ex[i] - x
		var dz := ez[i] - z
		if dx * dx + dz * dz < 1.7: _damage(i, dmg)

func _hit_chest(c: Dictionary, dmg: float) -> void:
	if c.hp <= 0.0: return
	var before := ceili(c.hp / c.max * 5.0)
	c.hp -= dmg
	c.flash = 1.0
	if c.hp <= 0.0:
		weapon += 1
		coins += 5.0 * mul_coin
		events.append(["chest_open", c.x, c.z, WEAPONS[mini(weapon, WEAPONS.size() - 1)]])
		chests.erase(c)
	elif ceili(c.hp / c.max * 5.0) < before:
		events.append(["rune", c.x, c.z, null])

# --- Boss ------------------------------------------------------------------

func _enter_boss() -> void:
	state = State.BOSS
	# The track stands still from here on, so everything left has to appear now
	_spawn(INF)
	if level.boss_name == "":
		events.append(["finale", 0.0, -30.0, null])
		return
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
	if boss.is_empty():
		if en == 0: _win()
		return
	boss.px = boss.x; boss.pz = boss.z
	boss.flash = maxf(0.0, boss.flash - DT * 7.0)
	boss.anim_t += DT
	if boss.z < -19.0:
		boss.z += (E_SPEED[0] if en > 12 else 9.0) * DT
		return
	boss.z += 0.25 * DT          # advances slowly: time pressure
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
			_summon(8 + int(8 * rage))
	events.append(["warn", sx, 0.0, null])

func _summon(n: int) -> void:
	for k in n:
		add_enemy(clampf(boss.x + rng.randf_range(-2.0, 2.0), -4.3, 4.3), boss.z + rng.randf_range(-2.5, 1.5), 0, level.enemy_hp)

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
