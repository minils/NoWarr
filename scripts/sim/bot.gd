class_name Bot
extends RefCounted
## Einfacher Spieler für Tests, Balance und Vorschaubilder.

static func steer(s: BattleSim) -> float:
	# 1. Angriffen des Bosses ausweichen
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
	# 2. Verschlossene Truhe aufschießen, im letzten Moment ausweichen
	for c in s.chests:
		if c.z > -4.5 and c.z < 1.0: return -signf(c.x) * 2.5
	# 3. Dichte der Gegner je Spur
	var lanes := PackedFloat32Array(); lanes.resize(9)
	var danger := 0.0
	for i in s.en:
		if s.ez[i] > -24.0 and s.ez[i] < 0.0:
			lanes[clampi(int(s.ex[i] + 4.5), 0, 8)] += 1.0 + (24.0 + s.ez[i]) * 0.06
			if s.ez[i] > -9.0: danger += 1.0
	if danger < 3.0 + s.total() * 0.4:
		for r in s.recruits:
			if r.z > -11.0 and r.z < 0.5: return r.x
	for c in s.chests:
		if c.z > -28.0 and danger < 6.0 + s.total() * 0.5: return c.x
	var top := -1
	for k in 9:
		if lanes[k] > 0.0 and (top < 0 or lanes[k] > lanes[top]): top = k
	if top >= 0: return top - 4.0
	for c in s.pickups:
		if c.z > -9.0 and c.z < 0.0: return c.x
	if not s.boss.is_empty(): return s.boss.x
	return s.sx
