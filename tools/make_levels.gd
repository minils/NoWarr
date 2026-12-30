extends SceneTree
## Writes levels/level_XX.tres. The files can be adjusted further in the editor afterwards.
## Levels in MADE are built by hand in scripts/data/levels, the others still follow the formula in _track().
## Every place covers two levels and every level brings something new. Only the last level has a boss.
## Columns: title, theme, sections, what is special here, horde, finale, HP, heavy, fast, captives, reward, hint
const T := [
	["Graveyard Gate", 0, 36, "rune", 16, 150, 1.0, 0.0, 0.03, 1.0, 60, "Shoot the cages open"],
	["Silent Graves", 0, 39, "rune fork swarm", 19, 175, 1.0, 0.0, 0.04, 1.0, 75, "Charge the rune stones"],
	["Pumpkin Field", 3, 42, "pumpkin rune pumpkin swarm", 22, 200, 1.1, 0.01, 0.05, 1.0, 90, "Pumpkins blow up the horde"],
	["Harvest Road", 3, 44, "fence pumpkin fence narrow rune", 24, 225, 1.2, 0.02, 0.05, 1.0, 100, "Shoot down the fences"],
	["Court of Banners", 1, 46, "bell fence rune bell fork swarm", 27, 250, 1.3, 0.02, 0.06, 1.05, 115, "The bell throws the horde back"],
	["Raven Tower", 1, 48, "portal fence bell portal rune narrow", 29, 275, 1.4, 0.03, 0.07, 1.05, 135, "Close the portals quickly"],
	["Frost Pass", 4, 50, "crystal rune crystal pumpkin swarm", 32, 300, 1.25, 0.02, 0.05, 1.05, 160, "Shoot through the crystals"],
	["Hall of Ice", 4, 52, "crystal portal fence bell swarm rune", 34, 320, 1.6, 0.04, 0.09, 1.1, 185, "Storm after storm"],
	["Sunken Crypt", 2, 54, "altar rune portal altar crystal fence", 36, 345, 1.7, 0.04, 0.10, 1.1, 215, "Two altars, but only one gift"],
	["Throne of Silence", 2, 58, "altar pumpkin fence bell portal crystal rune swarm narrow", 38, 370, 1.8, 0.05, 0.10, 1.1, 350, "Everything you have learned"],
]

## Hand-made levels by number: builder, rule, length, range of the squad, score for the second and third star, goal, hint
const MADE := {
	3: ["pumpkin_field", LevelData.Rule.CHAIN, 490.0, 23.0, Vector2(0.59, 0.79), "Let the pumpkins do the work", "Shoot the pumpkins, not the horde"],
	4: ["harvest_road", LevelData.Rule.ESCORT, 462.0, 29.0, Vector2(0.59, 0.95), "Bring the cargo home", "Protect the harvest wagon"],
	5: ["court_of_banners", LevelData.Rule.SIEGE, 150.0, 29.0, Vector2(0.59, 1.0), "Keep the banners flying", "Let nobody reach the banners"],
	7: ["frost_pass", LevelData.Rule.FLIGHT, 522.0, 25.0, Vector2(0.59, 0.95), "Stay ahead of the avalanche", "Run from the avalanche"],
}

## A calm start, then special sections between cages, with a chest and a campfire every now and then
func _track(count: int, special: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray(["cage", "open", "cage"])
	var k := 0
	while out.size() < count - 2:
		var i := out.size()
		if i % 9 == 5: out.append("chest")
		elif i % 9 == 8: out.append("open")
		elif i % 2 == 1:
			out.append(special[k % special.size()])
			k += 1
		else: out.append("cage")
	out.append_array(["open", "cage"])
	return out

func _initialize() -> void:
	for i in T.size():
		var r: Array = T[i]
		var l := LevelData.new()
		l.title = r[0]; l.theme = r[1]; l.level_seed = 100 + i * 17; l.track = _track(r[2], r[3].split(" ")); l.horde = r[4]; l.finale = r[5]
		l.enemy_hp = r[6]; l.brutes = r[7]; l.runners = r[8]; l.captives = r[9]; l.reward = r[10]; l.hint = r[11]
		l.grace = LevelData.FIRST + 2 * LevelData.SLOT
		if MADE.has(i + 1):
			var m: Array = MADE[i + 1]
			l.builder = load("res://scripts/data/levels/%s.gd" % m[0]); l.rule = m[1]; l.distance = m[2]; l.reach = m[3]; l.star_at = m[4]; l.goal = m[5]; l.hint = m[6]
			l.track = []
			l.grace = 150.0 if i != 4 else 60.0
		if i == T.size() - 1:
			l.boss_name = "The Nameless King"; l.boss_hp = 4000; l.boss_calm = 1.3
		ResourceSaver.save(l, "res://levels/level_%02d.tres" % (i + 1))
	print("Levels written: ", T.size())
	quit()
