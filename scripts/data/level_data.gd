class_name LevelData
extends Resource
## Describes a level. build_events() reproducibly generates everything on the track from it.

enum Place { GRAVEYARD, RUIN, CRYPT, FIELDS, FROST }
## What makes a level different from all others. NONE: a march along the stream, see scripts/data/levels/march.gd
enum Rule { NONE, CHAIN, ESCORT, SIEGE, FLIGHT }

@export var title := ""
@export var hint := ""             ## shown at the start: what is new in this level
@export var theme: Place = Place.GRAVEYARD
@export var level_seed := 1
@export var rule: Rule = Rule.NONE
@export var goal := "Keep your squad together"   ## what the second and third star are for
@export var star_at := Vector2(0.8, 0.93)       ## score needed for the second and third star, see BattleSim.score()
@export var builder: GDScript                    ## places everything on the track, see LevelBuilder
@export var distance := 800.0                    ## length of the track in metres; the squad runs 7 per second
@export var reach := 36.0                        ## how far the squad shoots; shorter brings the action closer
@export var specials: PackedStringArray = []     ## what a march meets, entries of March.SPECIALS
@export var strength := 14.0       ## expected damage per second at the start, see might()
@export var brutes := 0.0          ## share of heavy enemies
@export var runners := 0.0         ## share of fast enemies
@export var boss_name := ""        ## empty: the level ends at the end of the track, without a boss
@export var boss_hp := 120.0
@export var boss_calm := 1.0       ## above 1 the boss attacks less often and warns longer
@export var grace := 0.0           ## distance at the start in which the last three warriors cannot fall
@export var reward := 40

func length() -> float:
	return distance

## Damage per second that a squad should have after this many metres. Squad and weapons grow together, hence the square.
## Everything in a level scales with it: how tough the stream is and how long locks hold.
func might(d: float) -> float:
	return strength * pow(1.0 + d / 100.0, 2.0)

func build_events() -> Array:
	return builder.new(self).events()
