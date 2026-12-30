extends Node
## Rate-limited sound output so that hundreds of hits do not clip.

const SFX := {
	"shot": ["shot", -15.0, 0.075], "kill": ["bone", -11.0, 0.05], "loss": ["enemy_hurt", -7.0, 0.12],
	"recruit": ["recruit", -4.0, 0.05], "coin": ["coin", -10.0, 0.05], "rune": ["rune", -7.0, 0.05],
	"weapon": ["weapon_change", -1.0, 0.1], "chest_open": ["break", -5.0, 0.1], "cell_open": ["break", -2.0, 0.08], "convoy_open": ["break", 0.0, 0.1], "chest_crash": ["break", -2.0, 0.1], "burst": ["burst", -13.0, 0.09],
	"gold_open": ["coin", -2.0, 0.1], "arch_in": ["recruit", -9.0, 0.07], "arch_turn": ["rune", 0.0, 0.1], "arch_good": ["win", -6.0, 0.5],
	"arch_bad": ["enemy_hurt", 0.0, 0.1], "throw": ["shot", -8.0, 0.1], "vault_open": ["blast", 2.0, 0.2],
	"blast": ["blast", -3.0, 0.1], "boss": ["horn", -2.0, 1.0], "boss_dead": ["blast", 0.0, 0.2],
	"chip": ["bone", -9.0, 0.06], "cage_open": ["break", -3.0, 0.06], "fence_open": ["break", -1.0, 0.1], "shatter": ["break", -6.0, 0.1],
	"rune_full": ["rune", 0.0, 0.1], "rune_good": ["recruit", 0.0, 0.1], "rune_bad": ["enemy_hurt", 0.0, 0.1], "pumpkin_open": ["blast", -1.0, 0.1],
	"bell_open": ["bell", -1.0, 0.2], "portal": ["burst", -14.0, 0.2], "portal_open": ["blast", -5.0, 0.1], "altar_open": ["rune", -1.0, 0.1],
	"ice_open": ["break", 0.0, 0.1], "barricade_open": ["break", -1.0, 0.1], "cargo": ["break", -7.0, 0.15], "avalanche": ["blast", 1.0, 0.3],
	"banner_hit": ["enemy_hurt", -4.0, 0.15], "banner_down": ["bell", -3.0, 0.3], "say": ["horn", -9.0, 1.0], "rescue": ["horn", 0.0, 1.0], "halt_end": ["win", -8.0, 1.0],
	"win": ["win", -3.0, 1.0], "lost": ["lose", -3.0, 1.0], "click": ["click", -8.0, 0.03], "warn": ["warn", -9.0, 0.2],
}
var _streams := {}
var _last := {}
var _pool: Array[AudioStreamPlayer] = []
var _music := AudioStreamPlayer.new()
var _track := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p); _pool.append(p)
	add_child(_music)
	for k in SFX: _streams[k] = load("res://assets/sfx/%s.ogg" % SFX[k][0])
	apply()

func apply() -> void:
	AudioServer.set_bus_mute(0, not SaveGame.sound)

func play(id: String) -> void:
	if not SFX.has(id): return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last.get(id, -9.0) < SFX[id][2]: return
	_last[id] = now
	for p in _pool:
		if not p.playing:
			p.stream = _streams[id]
			p.volume_db = SFX[id][1]
			p.pitch_scale = randf_range(0.93, 1.07) if SFX[id][2] < 0.5 else 1.0
			p.play()
			return

func music(track: String) -> void:
	if track == _track: return
	_track = track
	var s: AudioStreamOggVorbis = load("res://assets/sfx/music_%s.ogg" % track)
	s.loop = true
	_music.stream = s
	_music.volume_db = -11.0
	_music.play()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED: AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_RESUMED: apply()
