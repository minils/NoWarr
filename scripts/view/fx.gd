class_name Fx
extends MultiMeshInstance3D
## Small CPU particle pool: sparks, bone splinters, magic bursts.

const CAP := 260
var _p := PackedVector3Array()
var _v := PackedVector3Array()
var _c := PackedColorArray()
var _life := PackedFloat32Array()
var _size := PackedFloat32Array()
var _grav := PackedFloat32Array()
var _n := 0
var _buf := PackedFloat32Array()

func _init(glow := false) -> void:
	for a in [_p, _v, _c, _life, _size, _grav]: a.resize(CAP)
	_buf.resize(CAP * 16)
	var mesh: Mesh
	var m: Material
	if glow:
		mesh = QuadMesh.new()
		mesh.size = Vector2(3.4, 3.4)
		m = ShaderMaterial.new()
		m.shader = preload("res://shaders/glow.gdshader")
	else:
		mesh = BoxMesh.new()
		mesh.size = Vector3.ONE
		m = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = CAP
	multimesh.visible_instance_count = 0
	material_override = m
	custom_aabb = AABB(Vector3(-20, -5, -80), Vector3(40, 30, 110))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func emit(at: Vector3, count: int, col: Color, speed: float, size := 0.12, life := 0.5, grav := 12.0) -> void:
	for k in count:
		var i := _n
		if _n < CAP: _n += 1
		else: i = randi() % CAP
		_p[i] = at + Vector3(randf_range(-0.2, 0.2), randf_range(0.0, 0.5), randf_range(-0.2, 0.2))
		_v[i] = Vector3(randf_range(-1, 1), randf_range(0.4, 1.6), randf_range(-1, 1)) * speed
		_c[i] = col.lightened(randf() * 0.3)
		_life[i] = life * randf_range(0.6, 1.2)
		_size[i] = size * randf_range(0.6, 1.3)
		_grav[i] = grav

## Throws something from one place to another in so many seconds
func toss(from: Vector3, to: Vector3, col: Color, size: float, secs: float) -> void:
	emit(from, 1, col, 0.0, size, secs, 14.0)
	var i := mini(_n, CAP) - 1
	_p[i] = from; _life[i] = secs; _size[i] = size
	_v[i] = (to - from) / secs + Vector3.UP * 7.0 * secs

func advance(dt: float, scroll: float) -> void:
	var i := 0
	while i < _n:
		_life[i] -= dt
		if _life[i] <= 0.0:
			_n -= 1
			_p[i] = _p[_n]; _v[i] = _v[_n]; _c[i] = _c[_n]; _life[i] = _life[_n]; _size[i] = _size[_n]; _grav[i] = _grav[_n]
			continue
		var v := _v[i]
		v.y -= _grav[i] * dt
		var p := _p[i] + v * dt
		p.z += scroll * dt
		if p.y < 0.06:
			p.y = 0.06
			v = Vector3(v.x * 0.5, absf(v.y) * 0.35, v.z * 0.5)
		_p[i] = p; _v[i] = v
		var s := _size[i] * minf(1.0, _life[i] * 5.0)
		var a := _life[i] * 9.0 + i
		var ca := cos(a) * s
		var sa := sin(a) * s
		var o := i * 16
		_buf[o] = ca; _buf[o + 1] = -sa; _buf[o + 2] = 0.0; _buf[o + 3] = p.x
		_buf[o + 4] = sa; _buf[o + 5] = ca; _buf[o + 6] = 0.0; _buf[o + 7] = p.y
		_buf[o + 8] = 0.0; _buf[o + 9] = 0.0; _buf[o + 10] = s; _buf[o + 11] = p.z
		var c := _c[i]
		_buf[o + 12] = c.r; _buf[o + 13] = c.g; _buf[o + 14] = c.b; _buf[o + 15] = 1.0
		i += 1
	if _n > 0: multimesh.buffer = _buf
	multimesh.visible_instance_count = _n
