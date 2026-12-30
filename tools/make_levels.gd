extends SceneTree
## Writes levels/level_XX.tres. The files can be adjusted further in the editor afterwards.
## What happens on the track is built by the scripts in scripts/data/levels. Levels in MADE have a rule and a script of their own,
## the others share march.gd and differ in their rows. Every place covers two levels. Only the last level has a boss.
## Columns: title, theme, length (0: as long as its rows), heavy, fast, reward, hint
const T := [
	["Graveyard Gate", 0, 0, 0.0, 0.02, 60, "Shoot into the arch, and warriors appear"],
	["Silent Graves", 0, 512, 0.01, 0.03, 75, "Prisoners or enemies? You choose."],
	["Pumpkin Field", 3, 702, 0.01, 0.0, 90, "Shoot the pumpkins, not the horde"],
	["Harvest Road", 3, 702, 0.02, 0.0, 100, "Protect the harvest wagon"],
	["Court of Banners", 1, 190, 0.02, 0.02, 115, "Let nobody reach the banners"],
	["Raven Tower", 1, 0, 0.03, 0.05, 135, "Close the portals quickly"],
	["Frost Pass", 4, 716, 0.02, 0.03, 160, "Run from the avalanche"],
	["Hall of Ice", 4, 0, 0.03, 0.06, 185, "Shoot through the crystals"],
	["Sunken Crypt", 2, 0, 0.04, 0.06, 215, "Two altars, but only one gift"],
	["Throne of Silence", 2, 0, 0.04, 0.06, 350, "Everything you have learned"],
]

## Rows of the marches: left, middle and right lane, then the stream. Letters: LevelBuilder.target(), signs: LevelBuilder.rows()
const ROWS := {
	1: [".a.-", "c.c-", "..x<", "a..>", "c.a|", ".x.<", "w.c>", "..a>", "x..>", "c.g<", "...=",
		"a.a-", "k.x<", "..C<", "a..>", "x.c>", ".w.|", "c.a<", "g.f<", "a..>", "...=", "...=",
		"A.c-", "x.k>", "c.A<", "..f<", "C.a>", "w..>", "a.x|", "c.C<", "A.f|", "...="],
	6: [".a.-", "c.x-", "p..<", "..c<", "a.k|", "x.p>", "c..>", "b.a|", "...=",
		"p.c-", "c.x|", "..a<", "w.p<", "k..>", "a.x>", ".b.|", "...=",
		"A.c-", "p.x>", ".c.|", "c.f<", "a.p<", "C..>", "b.k|", "...=", "...=",
		"p.A-", "x.c|", "f.c>", "p.a|", "A.w<", "b.C|", "...="],
	8: [".a.-", "c.x-", ".y.|", "c.a|", "x..>", ".y.=", "k.c<", "a.g<", "p.x>",
		".y.|", "C.a|", "...=", "w.y>", "..c>", "a.f<", "y..<", "c.k<", ".b.|", ".y.=",
		"A.x-", "y.c|", "p.a>", "c.f>", ".y.|", "C.C|", "..A<", "y.x<", "...=",
		"a.y>", "f.w|", "A..<", ".y.=", "C.x|", "...="],
	9: [".a.-", "l.l-", "c.x<", "a..>", "k.c>", "l.l|", "..a<", "x.g<", "w..>", "...=",
		"l.l-", "A..>", "c.f>", ".y.|", "m.a<", "l.l|", "p.x<", "C..>", "a.k>", "...=", "...=",
		"l.l-", "A.A|", "c.x<", "..f<", "l.l|", "p.C>", "y.a>", "w.m|", "l.l|", "f.A<", "..C<", "...="],
	10: [".a.-", "x.c-", "r..<", "k.a|", "p.x>", "b.c|", "...=", "l.l-", "a.o<", "w.y|", "..f<", "A.p>", "c.r>", ".b.|", "...=", "...=",
		"A.A-", "x.k|", "p.p|", "y.C|", "l.l|", "f.a<", "r.w<", "c.x>", ".y.=", "b..|", "C.A|", "p.f>", "l.l|", "A.m<", ".y.|", "...=", "...="],
}

## Share of the firepower that the stream takes, see LevelData.load
const LOAD := {1: 0.4, 6: 0.36, 8: 0.55, 9: 0.55, 10: 0.45}

## Marches where the squad cannot stay as complete as in the others: score for the second and third star
const STARS := {10: Vector2(0.38, 0.65)}

## Levels with their own rule: script, rule, score for the second and third star, goal
const MADE := {
	2: ["silent_graves", LevelData.Rule.CROSSING, Vector2(0.6, 0.95), "Free the prisoners"],
	3: ["pumpkin_field", LevelData.Rule.CHAIN, Vector2(0.4, 0.48), "Let the pumpkins do the work"],
	4: ["harvest_road", LevelData.Rule.ESCORT, Vector2(0.35, 0.7), "Bring the cargo home"],
	5: ["court_of_banners", LevelData.Rule.SIEGE, Vector2(0.59, 1.0), "Keep the banners flying"],
	7: ["frost_pass", LevelData.Rule.FLIGHT, Vector2(0.59, 0.95), "Stay ahead of the avalanche"],
}

func _initialize() -> void:
	for i in T.size():
		var r: Array = T[i]
		var l := LevelData.new()
		l.title = r[0]; l.theme = r[1]; l.level_seed = 100 + i * 17
		l.track = ROWS.get(i + 1, [])
		l.distance = r[2] if r[2] > 0 else March.length(l.track)
		l.brutes = r[3]; l.runners = r[4]; l.reward = r[5]; l.hint = r[6]
		l.grace = 200.0
		l.load = LOAD.get(i + 1, l.load)
		l.star_at = STARS.get(i + 1, l.star_at)
		# Players buy upgrades on the way, so later levels expect more
		l.strength = 18.0 * (1.0 + 0.14 * i)
		var m: Array = MADE.get(i + 1, ["march"])
		l.builder = load("res://scripts/data/levels/%s.gd" % m[0])
		if m.size() > 1: l.rule = m[1]; l.star_at = m[2]; l.goal = m[3]
		l.quota = 190
		if i == T.size() - 1: l.boss_name = "The Nameless King"; l.boss_hp = l.might(l.distance) * 14.0; l.boss_calm = 1.5
		ResourceSaver.save(l, "res://levels/level_%02d.tres" % (i + 1))
	print("Levels written: ", T.size())
	quit()
