class_name Bot
extends RefCounted
## Simple player for tests, balancing and preview images.

static func steer(s: BattleSim) -> float:
	# 1. Dodge boss attacks
	if not s.hazards.is_empty():
		var best := s.sx
		var best_cost := INF
		for k in 15:
			var x := -3.8 + k * 0.543
			var cost := absf(x - s.sx) * 0.15
			for h in s.hazards:
				cost += maxf(0.0, h.r + s.radius * 0.8 + 0.2 - absf(h.x - x)) * (3.0 if h.t < 1.2 else 1.0)
			if cost < best_cost:
				best_cost = cost; best = x
		return best
	# 2. Dodge what is still in the way at the last moment
	for c in s.chests + s.things:
		var k: String = c.get("kind", "chest")
		if c.z < -4.5 or c.z > 1.0 or k in ["cage", "convoy", "bell", "altar", "crystal", "ice"]: continue
		if k == "rune":
			if absf(c.x - s.sx) > 6.0: continue
			if s.lit(c) >= 3: return c.x
		if absf(c.x - s.sx) < c.get("w", 0.9) + s.radius + 0.3: return -signf(c.x) * 3.0
	# 3. Rules of single levels: light the pumpkin with the largest crowd around it, get through the ice
	if s.level.rule == LevelData.Rule.CHAIN:
		var light := _pumpkin(s)
		if not is_nan(light): return light
	if s.level.rule == LevelData.Rule.FLIGHT:
		var gap := _ice(s)
		if not is_nan(gap): return gap
	# 4. Fetch or shoot open whatever is worth more than what the stream takes in the meantime
	var greed := 1.0 if s.wagon.is_empty() and s.banners.is_empty() else 0.35     # cargo and banners do not come back
	var best := NAN
	var most := 0.0
	for r in s.recruits:
		if r.free or r.pen != 0 or r.z > 0.0: continue
		var way: float = absf(r.x - s.sx) / MOVE
		var eta: float = -r.z / maxf(1.0, s.scroll)
		if eta < way or eta > way + 0.6: continue
		var gain: float = r.n * greed - _slip(s, r.x, way + 0.3)
		if gain > most: most = gain; best = r.x
	if s.state == BattleSim.State.RUN:
		for t in s.chests + s.things:
			var kind: String = t.get("kind", "chest")
			if t.z < -s.level.reach + 1.0 or t.z > -2.0 or t.hp <= 0.0 or kind in ["crystal", "ice"] or t.get("rest", 0.0) > 0.0: continue
			var secs: float = t.hp / (s.dps() * 0.8)
			var worth: float = {"cage": t.get("n", 1), "fence": 5, "altar": 6, "bell": 6, "pumpkin": 7, "portal": 15, "rune": 4, "barricade": 5}.get(kind, 8)
			if kind == "convoy":
				# Every cell counts for itself
				secs /= t.left
				worth = t.n if t.gift == "warriors" else 10
			elif secs > -t.z / maxf(1.0, s.scroll) * 1.6 + 1.0: continue
			if kind == "altar" and t.gift == "weapon" and s.weapon < 3: worth += 2
			var gain: float = worth * greed - _slip(s, t.x, minf(secs, 1.0) + absf(t.x - s.sx) / MOVE)
			gain /= 0.6 + secs + absf(t.x - s.sx) * 0.2
			if gain > most: most = gain; best = t.x
	if not is_nan(best): return best
	# 5. Stand where the closest enemies are
	var top := 0.0
	var x: float = s.boss.x if not s.boss.is_empty() else s.sx
	var w := s.radius + 0.35
	for k in 17:
		var at := -4.0 + k * 0.5
		var sum := 0.0
		for i in s.en:
			if s.ez[i] < 0.0 and s.ez[i] > -s.level.reach + 2.0 and absf(s.ex[i] - at) < w: sum += (2.5 if _at_wagon(s, i) else 1.0) * (1.0 - 0.6 * absf(s.ex[i] - at) / w) / pow(3.0 - s.ez[i], 2.0)
		sum *= 1.0 - absf(at - s.sx) * 0.03
		if sum > top: top = sum; x = at
	if top > 0.0: return x
	for c in s.pickups:
		if c.z > -9.0 and c.z < 0.0: return c.x
	return x

const MOVE := 7.0

static func _at_wagon(s: BattleSim, i: int) -> bool:
	return not s.wagon.is_empty() and s.ez[i] < s.wagon.z and absf(s.ex[i] - s.wagon.x) < 1.2

static func _pumpkin(s: BattleSim) -> float:
	var best := NAN
	var most := 6.0
	for t in s.things:
		if t.kind != "pumpkin" or t.z < -s.level.reach + 1.0 or t.z > -4.0: continue
		var shielded := 0
		var crowd := 0.0
		for i in s.en:
			var d := Vector2(s.ex[i] - t.x, s.ez[i] - t.z)
			if d.length() < t.get("r", s.BLAST): crowd += 1.0
			if absf(d.x) < 0.5 and d.y > 0.3: shielded += 1
		for o in s.things:
			if o.kind == "pumpkin" and o.id != t.id and Vector2(o.x - t.x, o.z - t.z).length() < t.get("r", s.BLAST): crowd += 15.0
		if shielded > 2: continue
		crowd += t.z * 0.2
		if crowd > most: most = crowd; best = t.x + t.get("vx", 0.0) * 0.5
	return best

static func _ice(s: BattleSim) -> float:
	var best := NAN
	var cost := INF
	var front := -INF
	for t in s.things:
		if t.kind == "ice": front = maxf(front, t.z)
	if front < -s.level.reach + 2.0 or _slip(s, s.sx, 0.3) > 2.0: return best
	for t in s.things:
		if t.kind != "ice" or t.z < front - 1.0: continue
		var secs: float = t.hp / (s.dps() * 0.7) + absf(t.x - s.sx) / MOVE
		var late := maxf(0.0, secs + front / s.SCROLL) * 2.1
		var c: float = secs - (1.2 * t.n if late < s.chase - 3.0 else 0.0)
		if c < cost: cost = c; best = t.x
	return best

## Rough number of enemies that get past if the squad stays at x for so long and only then turns back to the stream
static func _slip(s: BattleSim, x: float, secs: float) -> float:
	var w := s.radius + 0.3
	var speed: float = s.scroll + s.E_SPEED[0] + (0.0 if s.halt.is_empty() else s.halt.push)
	var far: float = (secs + 0.45) * speed
	var n := 0.0
	for i in s.en:
		if s.ez[i] < 0.0 and -s.ez[i] < far + (0.0 if s.wagon.is_empty() or not _at_wagon(s, i) else 4.0) and absf(s.ex[i] - x) > w: n += 1.0
	return n
