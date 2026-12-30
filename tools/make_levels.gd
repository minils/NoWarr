extends SceneTree
## Writes levels/level_XX.tres. The files can be adjusted further in the editor afterwards.
## Columns: title, theme, sections, horde, growth, HP, heavy, fast, camps, chests, forks, narrows, boss kind, boss name, boss HP, reward
const T := [
	["Graveyard Gate", 0, 14, 19, 1.6, 1.0, 0.0, 0.05, 1.3, 1, 0, 0, 0, "Gatekeeper Morn", 600, 55],
	["Silent Graves", 0, 15, 19, 1.7, 1.0, 0.0, 0.06, 1.5, 1, 1, 0, 0, "Grave Knight Osric", 1000, 70],
	["Misty Path", 0, 16, 23, 1.8, 1.1, 0.02, 0.07, 1.5, 2, 1, 1, 1, "Necromancer Velka", 1300, 85],
	["Crumbled Wall", 1, 17, 21, 1.8, 1.2, 0.03, 0.08, 1.75, 2, 1, 1, 0, "Reeve Harrow", 1700, 90],
	["Court of Banners", 1, 18, 25, 2.0, 1.3, 0.04, 0.09, 1.6, 2, 2, 1, 0, "Standard-Bearer Ulf", 2500, 110],
	["Raven Tower", 1, 18, 26, 2.0, 1.4, 0.05, 0.10, 1.6, 3, 1, 2, 1, "Raven Master Quill", 3200, 130],
	["Candle Passage", 2, 19, 28, 2.1, 1.55, 0.05, 0.11, 1.6, 3, 2, 1, 1, "Wick Priest Yarn", 4000, 155],
	["Hall of Bones", 2, 20, 28, 2.1, 1.7, 0.06, 0.12, 1.6, 3, 2, 2, 0, "Bone Lord Brakk", 4600, 180],
	["Sunken Crypt", 2, 21, 30, 2.2, 1.85, 0.07, 0.13, 1.7, 3, 2, 2, 1, "Deepcaller Ysh", 5800, 210],
	["Throne of Silence", 2, 23, 34, 2.3, 2.0, 0.08, 0.14, 1.7, 4, 2, 2, 0, "The Nameless King", 7800, 300],
]

func _initialize() -> void:
	for i in T.size():
		var r: Array = T[i]
		var l := LevelData.new()
		l.title = r[0]; l.theme = r[1]; l.level_seed = 100 + i * 17; l.slots = r[2]; l.horde = r[3]; l.horde_growth = r[4]
		l.enemy_hp = r[5]; l.brutes = r[6]; l.runners = r[7]; l.recruits = r[8]; l.chests = r[9]; l.dividers = r[10]
		l.narrows = r[11]; l.boss_kind = r[12]; l.boss_name = r[13]; l.boss_hp = r[14]; l.reward = r[15]
		l.boss_calm = [1.4, 1.2, 1.1][i] if i < 3 else 1.0
		ResourceSaver.save(l, "res://levels/level_%02d.tres" % (i + 1))
	print("Levels written: ", T.size())
	quit()
