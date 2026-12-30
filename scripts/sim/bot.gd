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
	# 2. At the last moment: walk into full arches, dodge everything that is still closed
	var close := s.things.filter(func(t): return t.z > -5.5 and t.z < 1.0 and not t.kind in ["bell", "altar", "crystal", "ice", "vault"] and not t.has("line"))
	if not close.is_empty():
		var prize := 0.0
		var to := s.sx
		var tight := false
		for k in 13:
			var x := -3.0 + k * 0.5
			var v := -absf(x - s.sx) * 0.05
			for t in close:
				if absf(t.x - x) > s.grip(t) + 0.1: continue
				tight = true
				match t.kind:
					"arch": v += t.count
					"rune": v += 3.0 if s.lit(t) >= 3 else -2.0
					"cage", "chest", "gold", "convoy": v -= s.total() / 20.0 + 1.0 if t.might > 0.0 else 0.0
					_: v -= 3.0 + s.total() / 8.0
			if k == 0 or v > prize: prize = v; to = x
		if tight and absf(to - s.sx) > 0.3: return to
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
		for t in s.things:
			var kind: String = t.kind
			if t.z < -s.level.reach + 1.0 or t.z > -2.0 or t.hp <= 0.0 or kind in ["crystal", "ice"] or t.get("rest", 0.0) > 0.0: continue
			var secs: float = t.hp / (s.dps() * 0.8)
			var left: float = -t.z / maxf(1.0, t.get("pace", s.scroll))
			var worth: float = {"cage": t.get("n", 1), "altar": 6, "bell": 6, "pumpkin": 7, "portal": 15, "rune": 4, "gold": 3, "chest": 9, "vault": 5}.get(kind, 5)
			if kind in ["convoy", "vault"]:
				# Every cell counts for itself
				secs /= t.left
				worth = t.n if t.gift == "warriors" else 9
			elif kind == "arch":
				# What will stand in it if half of the remaining time goes into it
				secs = 1.0
				worth = minf(t.count + left * 0.5 * s.dps() * 0.8 / t.cost, s.dps() * 0.8 / t.cost)
			elif secs > left + 1.0 and not t.has("line"): continue
			if kind == "altar" and t.gift == "weapon" and s.weapon < 3: worth += 2
			var gain: float = worth * greed - _slip(s, t.x, minf(secs, 1.0) + absf(t.x - s.sx) / MOVE)
			gain /= 0.6 + secs + absf(t.x - s.sx) * 0.2
			# Finish what was begun
			if absf(t.x - s.target_x) < 0.6: gain *= 1.5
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

## Rough number of warriors it costs if the squad stays at x for so long and only then turns back to the stream.
## Enemies run at the squad wherever it is, so most of them still end up in front of its shots.
static func _slip(s: BattleSim, x: float, secs: float) -> float:
	var w := s.radius + 0.3
	var speed: float = s.scroll + s.E_SPEED[0] + (0.0 if s.halt.is_empty() else s.halt.push)
	var far: float = (secs + 0.45) * speed
	var n := 0.0
	for i in s.en:
		if s.ez[i] < 0.0 and -s.ez[i] < far + (0.0 if s.wagon.is_empty() or not _at_wagon(s, i) else 4.0) and absf(s.ex[i] - x) > w: n += 1.0 if _at_wagon(s, i) or not s.banners.is_empty() else 0.3
	return n
