extends Node
## Save game: unlocked levels, coins, upgrades and settings.

const LEVELS := 10
const STAR_COINS := 25             ## for every star earned for the first time
const LANGUAGES := {"en": "English", "de": "Deutsch"}
const UPGRADES := {
	"start": {"name": "Starting warriors", "text": "+1 archer at the start", "cost": 60, "max": 8},
	"damage": {"name": "Damage", "text": "+10% damage", "cost": 40, "max": 15},
	"rate": {"name": "Fire rate", "text": "+6% speed", "cost": 45, "max": 12},
	"coin": {"name": "Coin bonus", "text": "+15% coins", "cost": 50, "max": 8},
}

var path := "user://save.json"
var unlocked := 1
var stars: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]      ## best result of every level
var coins := 0
var up := {"start": 0, "damage": 0, "rate": 0, "coin": 0}
var sound := true
var lang := "en"        ## defaults to the system language if supported
var fancy := true       ## high graphics: shadows, more grass and particles, full resolution
var tilt := false       ## steer by tilting instead of swiping
var tilt_sens := 3      ## 1 (calm) to 5 (direct)
var current := 1        ## most recently selected level

func _ready() -> void:
	lang = OS.get_locale_language()
	load_game()
	set_language(lang)

func set_language(code: String) -> void:
	lang = code if LANGUAGES.has(code) else "en"
	TranslationServer.set_locale(lang)

func load_game() -> void:
	if not FileAccess.file_exists(path): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary: return
	unlocked = clampi(int(d.get("unlocked", 1)), 1, LEVELS + 1)
	coins = maxi(0, int(d.get("coins", 0)))
	sound = bool(d.get("sound", true))
	lang = str(d.get("lang", lang))
	fancy = bool(d.get("fancy", true))
	tilt = bool(d.get("tilt", false))
	tilt_sens = clampi(int(d.get("tilt_sens", 3)), 1, 5)
	var u = d.get("up", {})
	if u is Dictionary:
		for k in up: up[k] = clampi(int(u.get(k, 0)), 0, UPGRADES[k].max)
	var st = d.get("stars", [])
	if st is Array:
		for i in mini(st.size(), LEVELS): stars[i] = clampi(int(st[i]), 0, 3)
	current = mini(unlocked, LEVELS)

func save_game() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"unlocked": unlocked, "coins": coins, "stars": stars, "up": up, "sound": sound, "lang": lang, "fancy": fancy, "tilt": tilt, "tilt_sens": tilt_sens}))

func cost(id: String) -> int:
	return roundi(UPGRADES[id].cost * pow(1.3, up[id]))

func buy(id: String) -> bool:
	if up[id] >= UPGRADES[id].max or coins < cost(id): return false
	coins -= cost(id)
	up[id] += 1
	save_game()
	return true

## Books the result of a battle and returns the extra coins for new stars. The victory alone opens the next level.
func finish(level: int, won: bool, earned: int, new_stars := 0) -> int:
	var bonus := maxi(0, new_stars - stars[level - 1]) * STAR_COINS
	stars[level - 1] = maxi(stars[level - 1], new_stars)
	coins += earned + bonus
	if won: unlocked = mini(maxi(unlocked, level + 1), LEVELS + 1)
	save_game()
	return bonus

func level_path(n: int) -> String:
	return "res://levels/level_%02d.tres" % n
