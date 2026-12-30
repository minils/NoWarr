extends SceneTree
## Writes levels/level_XX.tres. The files can be adjusted further in the editor afterwards.
## What happens on the track is built by the scripts in scripts/data/levels. Levels in MADE have a rule and a script of their own,
## the others share march.gd and differ in their specials. Every place covers two levels. Only the last level has a boss.
## Columns: title, theme, specials, length, heavy, fast, reward, hint
const T := [
	["Graveyard Gate", 0, "rune pen", 720, 0.0, 0.02, 60, "Shoot the prison wagons open"],
	["Silent Graves", 0, "rune fork pen rune narrow", 800, 0.01, 0.03, 75, "Charge the rune stones"],
	["Pumpkin Field", 3, "", 840, 0.01, 0.0, 90, "Shoot the pumpkins, not the horde"],
	["Harvest Road", 3, "", 770, 0.02, 0.0, 100, "Protect the harvest wagon"],
	["Court of Banners", 1, "", 180, 0.02, 0.02, 115, "Let nobody reach the banners"],
	["Raven Tower", 1, "portal bell portal pen narrow portal", 860, 0.03, 0.05, 135, "Close the portals quickly"],
	["Frost Pass", 4, "", 806, 0.02, 0.03, 160, "Run from the avalanche"],
	["Hall of Ice", 4, "crystal portal crystal bell crystal rune", 900, 0.03, 0.06, 185, "Shoot through the crystals"],
	["Sunken Crypt", 2, "altar rune altar portal altar crystal", 920, 0.04, 0.06, 215, "Two altars, but only one gift"],
	["Throne of Silence", 2, "pen rune bell altar pumpkin portal crystal", 940, 0.04, 0.06, 350, "Everything you have learned"],
]

## Levels with their own rule: script, rule, score for the second and third star, goal
const MADE := {
	3: ["pumpkin_field", LevelData.Rule.CHAIN, Vector2(0.5, 0.62), "Let the pumpkins do the work"],
	4: ["harvest_road", LevelData.Rule.ESCORT, Vector2(0.6, 0.95), "Bring the cargo home"],
	5: ["court_of_banners", LevelData.Rule.SIEGE, Vector2(0.59, 1.0), "Keep the banners flying"],
	7: ["frost_pass", LevelData.Rule.FLIGHT, Vector2(0.59, 0.95), "Stay ahead of the avalanche"],
}

func _initialize() -> void:
	for i in T.size():
		var r: Array = T[i]
		var l := LevelData.new()
		l.title = r[0]; l.theme = r[1]; l.level_seed = 100 + i * 17; l.specials = r[2].split(" ", false); l.distance = r[3]
		l.brutes = r[4]; l.runners = r[5]; l.reward = r[6]; l.hint = r[7]
		l.grace = 200.0
		# Players buy upgrades on the way, so later levels expect more
		l.strength = 14.0 * (1.0 + 0.14 * i)
		var m: Array = MADE.get(i + 1, ["march"])
		l.builder = load("res://scripts/data/levels/%s.gd" % m[0])
		if m.size() > 1: l.rule = m[1]; l.star_at = m[2]; l.goal = m[3]
		if i == T.size() - 1: l.boss_name = "The Nameless King"; l.boss_hp = l.might(l.distance) * 14.0; l.boss_calm = 1.3
		ResourceSaver.save(l, "res://levels/level_%02d.tres" % (i + 1))
	print("Levels written: ", T.size())
	quit()
