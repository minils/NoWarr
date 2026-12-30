extends SceneTree
## Schreibt levels/level_XX.tres. Danach lassen sich die Dateien im Editor weiter anpassen.
## Spalten: Titel, Thema, Abschnitte, Horde, Zuwachs, HP, schwer, schnell, Lager, Truhen, Gabeln, Engstellen, Boss, Name, Boss-HP, Lohn
const T := [
	["Friedhofstor", 0, 13, 11, 1.2, 1.0, 0.0, 0.0, 1.5, 1, 0, 0, 0, "Torwächter Morn", 700, 40],
	["Stille Gräber", 0, 15, 15, 1.6, 1.0, 0.0, 0.05, 1.5, 1, 1, 0, 0, "Grabritter Osric", 1100, 55],
	["Nebelpfad", 0, 16, 19, 1.8, 1.1, 0.02, 0.07, 1.5, 2, 1, 1, 1, "Nekromantin Velka", 1500, 70],
	["Zerfallene Mauer", 1, 17, 22, 1.9, 1.2, 0.03, 0.08, 1.5, 2, 1, 1, 0, "Burgvogt Harrow", 2600, 90],
	["Hof der Banner", 1, 18, 24, 2.0, 1.3, 0.04, 0.09, 1.6, 2, 2, 1, 0, "Bannerträger Ulf", 3600, 110],
	["Turm der Raben", 1, 18, 26, 2.0, 1.4, 0.05, 0.10, 1.6, 3, 1, 2, 1, "Rabenmeister Quill", 4500, 130],
	["Kerzengang", 2, 19, 28, 2.1, 1.55, 0.05, 0.11, 1.6, 3, 2, 1, 1, "Dochtpriester Yarn", 5500, 155],
	["Halle der Knochen", 2, 20, 30, 2.1, 1.7, 0.06, 0.12, 1.6, 3, 2, 2, 0, "Knochenfürst Brakk", 8000, 180],
	["Versunkene Gruft", 2, 21, 32, 2.2, 1.85, 0.07, 0.13, 1.7, 3, 2, 2, 1, "Tiefenruferin Ysh", 10000, 210],
	["Thron der Stille", 2, 23, 34, 2.3, 2.0, 0.08, 0.14, 1.7, 4, 2, 2, 0, "Der Namenlose König", 14000, 300],
]

func _initialize() -> void:
	for i in T.size():
		var r: Array = T[i]
		var l := LevelData.new()
		l.title = r[0]; l.theme = r[1]; l.level_seed = 100 + i * 17; l.slots = r[2]; l.horde = r[3]; l.horde_growth = r[4]
		l.enemy_hp = r[5]; l.brutes = r[6]; l.runners = r[7]; l.recruits = r[8]; l.chests = r[9]; l.dividers = r[10]
		l.narrows = r[11]; l.boss_kind = r[12]; l.boss_name = r[13]; l.boss_hp = r[14]; l.reward = r[15]
		ResourceSaver.save(l, "res://levels/level_%02d.tres" % (i + 1))
	print("Level geschrieben: ", T.size())
	quit()
