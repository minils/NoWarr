extends LevelBuilder
class_name March
## A march past rows of targets. Used by all levels without a rule of their own; what they meet stands in
## tools/make_levels.gd, one short text per row, see LevelBuilder.rows().

const START := 66.0                ## first row
const REST := 40.0                 ## room for the great prison behind the last one

func _build() -> void:
	opening()
	rows(START, lv.track, lv.load)
	if lv.boss_name == "": finale(lv.distance - 30.0)

static func length(track: Array) -> float:
	return START + track.size() * GAP + REST
