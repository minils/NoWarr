class_name CrowdRenderer
extends MultiMeshInstance3D
## Draws any number of figures of one kind in a single draw call.

const STRIDE := 16
var anims := {}
var capacity := 0
var scale_f := 1.0
var _buf := PackedFloat32Array()
var _n := 0
var mat: ShaderMaterial

func _init(id: String, tex: String, cap: int, scl: float, params := {}) -> void:
	var mesh: ArrayMesh = load("res://assets/baked/%s.res" % id)
	anims = mesh.get_meta("anims")
	capacity = cap
	scale_f = scl
	mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/crowd.gdshader")
	mat.set_shader_parameter("pos_tex", mesh.get_meta("pos"))
	mat.set_shader_parameter("nrm_tex", mesh.get_meta("nrm"))
	mat.set_shader_parameter("albedo", load("res://assets/tex/%s.png" % tex))
	mat.set_shader_parameter("stone_tex", load("res://assets/tex/detail_stone.png"))
	for k in params: mat.set_shader_parameter(k, params[k])
	material_override = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = cap
	mm.visible_instance_count = 0
	multimesh = mm
	custom_aabb = AABB(Vector3(-20, -5, -80), Vector3(40, 20, 110))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_buf.resize(cap * STRIDE)

func begin() -> void:
	_n = 0

## dir = 1 faces the camera, -1 faces away. With still = true, phase is a fixed frame.
func add(x: float, y: float, z: float, anim: Vector2i, phase: float, flash := 0.0, dir := 1.0, scl := 1.0, still := false) -> void:
	if _n >= capacity: return
	var s := scale_f * scl
	var o := _n * STRIDE
	_buf[o] = s * dir; _buf[o + 3] = x
	_buf[o + 5] = s; _buf[o + 7] = y
	_buf[o + 10] = s * dir; _buf[o + 11] = z
	_buf[o + 12] = anim.x; _buf[o + 13] = -anim.y if still else anim.y
	_buf[o + 14] = phase; _buf[o + 15] = flash
	_n += 1

func finish() -> void:
	if _n > 0: multimesh.buffer = _buf
	multimesh.visible_instance_count = _n
