extends SceneTree
## Writes levels/level_XX.tres. The files can be adjusted further in the editor afterwards.
## Every place covers two levels and nearly every level brings something new.
## Columns: title, theme, track, horde, finale, HP, heavy, fast, captives, boss kind, boss name, boss HP, reward, hint
const T := [
	["Graveyard Gate", 0, "cage cage rune cage chest rune cage", 12, 100, 1.0, 0.0, 0.05, 2.5, 0, "Gatekeeper Morn", 420, 55, "Shoot the cages open"],
	["Silent Graves", 0, "cage rune cage fork chest cage rune cage", 14, 120, 1.0, 0.0, 0.06, 2.5, 0, "Grave Knight Osric", 560, 70, "Charge the rune stones"],
	["Pumpkin Field", 3, "cage cage pumpkin rune pumpkin chest pumpkin cage", 12, 115, 1.05, 0.02, 0.06, 2.9, 1, "Necromancer Velka", 650, 85, "Pumpkins blow up the horde"],
	["Harvest Road", 3, "cage fence pumpkin cage fence chest narrow fence", 16, 150, 1.2, 0.03, 0.08, 2.5, 0, "Reeve Harrow", 800, 90, "Shoot down the fences"],
	["Court of Banners", 1, "cage bell cage rune bell chest fork cage", 18, 170, 1.3, 0.04, 0.09, 2.6, 0, "Standard-Bearer Ulf", 950, 110, "The bell throws the horde back"],
	["Raven Tower", 1, "cage portal fence cage portal chest bell portal cage", 19, 190, 1.4, 0.05, 0.10, 2.6, 1, "Raven Master Quill", 1150, 130, "Close the portals quickly"],
	["Frost Pass", 4, "cage crystal cage rune crystal chest cage crystal fence", 21, 215, 1.55, 0.05, 0.11, 2.6, 2, "Frost Knight Hakon", 1500, 155, "Shoot through the crystals"],
	["Hall of Ice", 4, "cage crystal portal cage bell chest crystal narrow cage", 22, 235, 1.7, 0.06, 0.12, 2.6, 2, "Bone Lord Brakk", 1500, 180, "Find the gap in the ice"],
	["Sunken Crypt", 2, "cage altar cage rune altar chest portal altar cage", 24, 260, 1.85, 0.07, 0.13, 2.7, 1, "Deepcaller Ysh", 2100, 210, "Two altars, but only one gift"],
	["Throne of Silence", 2, "cage altar pumpkin fence bell portal crystal chest rune altar cage", 27, 310, 2.0, 0.08, 0.14, 2.7, 0, "The Nameless King", 2800, 300, "Everything you have learned"],
]

func _initialize() -> void:
	for i in T.size():
		var r: Array = T[i]
		var l := LevelData.new()
		l.title = r[0]; l.theme = r[1]; l.level_seed = 100 + i * 17; l.track = r[2].split(" "); l.horde = r[3]; l.finale = r[4]
		l.enemy_hp = r[5]; l.brutes = r[6]; l.runners = r[7]; l.captives = r[8]
		l.boss_kind = r[9]; l.boss_name = r[10]; l.boss_hp = r[11]; l.reward = r[12]; l.hint = r[13]
		l.boss_calm = [1.4, 1.2, 1.1][i] if i < 3 else 1.0
		ResourceSaver.save(l, "res://levels/level_%02d.tres" % (i + 1))
	print("Levels written: ", T.size())
	quit()
