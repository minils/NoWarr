class_name Tilt
extends RefCounted
## Steuerung über den Bewegungssensor. Die Haltung beim Start gilt als Mitte.

const FULL := [32.0, 26.0, 20.0, 15.0, 11.0]   ## Grad bis zum Bahnrand, je Empfindlichkeit
const DEAD := 1.2

var neutral := 0.0
var _angle := 0.0
var _samples := 0

## Seitliche Neigung in Grad, positiv = rechte Kante nach unten
static func roll(g: Vector3) -> float:
	return rad_to_deg(atan2(g.x, sqrt(g.y * g.y + g.z * g.z)))

static func to_target(angle: float, sens: int) -> float:
	var a := signf(angle) * maxf(0.0, absf(angle) - DEAD)
	return clampf(a / (FULL[clampi(sens, 1, 5) - 1] - DEAD), -1.0, 1.0) * BattleSim.HALF

## Pfeiltasten oder A/D: -1 links, 1 rechts
static func keys() -> float:
	var right := Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)
	var left := Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)
	return float(right) - float(left)

## Am PC gibt es keinen Sensor: Dort kippen die Tasten ein gedachtes Handy um 25 Grad.
static func read_sensor() -> Vector3:
	if not OS.has_feature("mobile"):
		return Vector3(0, -9.8, 0).rotated(Vector3.BACK, deg_to_rad(25.0) * keys())
	var g := Input.get_gravity()
	return g if g.length() > 1.0 else Input.get_accelerometer()

func recalibrate() -> void:
	_samples = 0

## Liefert die Zielposition oder NAN, solange kein Sensorwert da ist.
func update(g: Vector3, dt: float, sens: int) -> float:
	if g.length() < 1.0: return NAN
	var r := roll(g)
	if _samples < 12:
		# Mitte aus den ersten Messwerten mitteln
		neutral = r if _samples == 0 else lerpf(neutral, r, 1.0 / (_samples + 1))
		_samples += 1
		_angle = 0.0
		return 0.0
	_angle = lerpf(_angle, r - neutral, minf(1.0, dt * 14.0))
	return to_target(_angle, sens)
