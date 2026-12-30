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
		if c.z < -4.5 or c.z > 1.0 or k in ["cage", "bell", "altar", "crystal"]: continue
		if k == "rune":
			if absf(c.x - s.sx) > 6.0: continue
			if s.lit(c) >= 3: return c.x
		if absf(c.x - s.sx) < c.get("w", 0.9) + s.radius + 0.3: return -signf(c.x) * 3.0
	var idle := _losses(s, 0.0)
	# 3. Fetch recruits if the enemies can still be shot in time afterwards
	for r in s.recruits:
		if r.free or r.pen != 0: continue
		var way: float = absf(r.x - s.sx) / MOVE
		var eta: float = -r.z / BattleSim.SCROLL
		if eta > -0.1 and eta < way + 0.5 and _losses(s, way * 2.0 + 0.3) - idle <= r.n: return r.x
	# 4. Shoot things open while the enemies leave time for it
	var best: Dictionary = {}
	for t in s.chests + s.things:
		if t.z < -BattleSim.RANGE + 1.0 or t.z > -2.0 or t.hp <= 0.0 or t.get("kind", "") == "crystal": continue
		if s.state != BattleSim.State.RUN: continue
		var need: float = t.hp / (s.dps() * 0.8) + absf(t.x - s.sx) / MOVE
		var worth: int = {"cage": t.get("n", 1), "fence": 4, "altar": 4, "bell": 5, "pumpkin": 7, "portal": 7, "rune": 4}.get(t.get("kind", "chest"), 5)
		if _losses(s, need) - idle > worth: continue
		if t.get("kind", "") == "altar" and t.gift == "weapon" and s.weapon > 0: continue
		if best.is_empty() or t.z > best.z + 1.0: best = t
	if not best.is_empty(): return best.x
	# 5. Stand where the closest enemies are
	var top := 0.0
	var x: float = s.boss.x if not s.boss.is_empty() else s.sx
	var w := s.radius + 0.35
	for k in 17:
		var at := -4.0 + k * 0.5
		var sum := 0.0
		for i in s.en:
			if s.ez[i] < 0.0 and s.ez[i] > -32.0 and absf(s.ex[i] - at) < w: sum += 1.0 / pow(3.0 - s.ez[i], 2.0)
		sum *= 1.0 - absf(at - s.sx) * 0.03
		if sum > top: top = sum; x = at
	if top > 0.0: return x
	for c in s.pickups:
		if c.z > -9.0 and c.z < 0.0: return c.x
	return x

const MOVE := 7.0

## Rough number of enemies that get through if the squad starts shooting after the given delay
static func _losses(s: BattleSim, delay: float) -> int:
	var order := []
	for i in s.en:
		if s.ez[i] < 0.0 and s.ez[i] > -30.0: order.append([-s.ez[i] / (s.SCROLL + s.E_SPEED[s.ety[i]]), s.ehp[i]])
	order.sort_custom(func(a, b): return a[0] < b[0])
	var rate := s.dps() * 0.6
	var t := delay
	var lost := 0
	for e in order:
		if t + e[1] / rate > e[0]: lost += 1
		else: t += e[1] / rate
	return lost
