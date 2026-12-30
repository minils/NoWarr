class_name Kit
extends RefCounted
## Builds things from simple shapes and joins them to one mesh, so that a cart full of bars and boards takes only
## a few draw calls. Finished meshes are kept, because the same carts come again and again.

static var _done := {}
static var _mat: ShaderMaterial

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()

func add(mesh: PrimitiveMesh, col: Color, at: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> Kit:
	var a := mesh.get_mesh_arrays()
	var b := Basis.from_euler(rot).scaled_local(scl)
	var from := _v.size()
	for p: Vector3 in a[Mesh.ARRAY_VERTEX]: _v.append(b * p + at)
	var nb := b.inverse().transposed()
	for p: Vector3 in a[Mesh.ARRAY_NORMAL]: _n.append((nb * p).normalized()); _c.append(col)
	for k: int in a[Mesh.ARRAY_INDEX]: _i.append(from + k)
	return self

func box(x: float, y: float, z: float, col: Color, at: Vector3, rot := Vector3.ZERO) -> Kit:
	var m := BoxMesh.new(); m.size = Vector3(x, y, z)
	return add(m, col, at, rot)

func tube(r: float, h: float, col: Color, at: Vector3, rot := Vector3.ZERO, r2 := -1.0, seg := 7) -> Kit:
	var m := CylinderMesh.new()
	m.top_radius = r if r2 < 0.0 else r2; m.bottom_radius = r; m.height = h; m.radial_segments = seg; m.rings = 0
	return add(m, col, at, rot)

func ball(r: float, col: Color, at: Vector3, scl := Vector3.ONE) -> Kit:
	var m := SphereMesh.new(); m.radius = r; m.height = r * 2.0; m.radial_segments = 9; m.rings = 5
	return add(m, col, at, Vector3.ZERO, scl)

func ring(inner: float, outer: float, col: Color, at: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE, seg := 16) -> Kit:
	var m := TorusMesh.new(); m.inner_radius = inner; m.outer_radius = outer; m.rings = seg; m.ring_segments = 6
	return add(m, col, at, rot, scl)

func spike(size: Vector3, col: Color, at: Vector3, rot := Vector3.ZERO) -> Kit:
	var m := PrismMesh.new(); m.size = size
	return add(m, col, at, rot)

func mesh() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_COLOR] = _c; a[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## Node showing the mesh of this name; make fills a Kit with its shapes when it is needed for the first time
static func node(id: String, make: Callable, parent: Node3D, at := Vector3.ZERO) -> MeshInstance3D:
	if not _done.has(id):
		var k := Kit.new()
		make.call(k)
		_done[id] = k.mesh()
	if not _mat:
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://shaders/kit.gdshader")
	var m := MeshInstance3D.new()
	m.mesh = _done[id]
	m.material_override = _mat
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if SaveGame.fancy else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m
