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
	# 2. Dodge a sealed chest at the last moment
	for c in s.chests:
		if c.z > -4.5 and c.z < 1.0: return -signf(c.x) * 2.5
	# 3. Fetch recruits if the enemies can still be shot in time afterwards
	for r in s.recruits:
		var way: float = absf(r.x - s.sx) / MOVE
		var eta: float = -r.z / BattleSim.SCROLL
		if eta > -0.1 and eta < way + 0.5 and _losses(s, way * 2.0 + 0.3) - _losses(s, 0.0) <= r.n: return r.x
	# 4. Stand in front of the closest danger: a column or a chest
	var near := -30.0
	var x := s.sx
	for i in s.en:
		if s.ez[i] < 0.0 and s.ez[i] > near: near = s.ez[i]
	if near > -30.0:
		var sum := 0.0
		var n := 0
		for i in s.en:
			if s.ez[i] < 0.0 and s.ez[i] > near - 3.0: sum += s.ex[i]; n += 1
		x = sum / n
	for c in s.chests:
		if c.z > -30.0 and c.z > near - 4.0: x = c.x
	if near > -30.0 or not s.chests.is_empty(): return x
	for c in s.pickups:
		if c.z > -9.0 and c.z < 0.0: return c.x
	if not s.boss.is_empty(): return s.boss.x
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
