extends RefCounted
const Rack := preload("res://src/art/awning_rack.gd")
## For the short time a person is in the split, both flaps meet the same
## moving capsules. Work in the flap's local space, including a falling roller.
var _actor: Node3D
var _shapes: Array[CollisionShape3D] = []
var _vertices: Array[PackedVector3Array] = []
var _triangles := PackedInt32Array()
var _edge: Array[int]
var _caught := {}
var _tried := false
var _held := 0.0
var _count := 0
var _flap: SolverCloth
var _roller: bool
var _left := 0.75
var contacts := 0


func start(person: Node3D, flap: SolverCloth, roller: bool, rack: Rack, edge: Array[int]) -> bool:
	_edge = edge
	_actor = person
	_flap = flap
	_roller = roller
	if person is Player:
		_add(person.collision)
	elif person is HumanBody:
		for part in person.parts.values():
			for child in part.get_children():
				if child is CollisionShape3D:
					_add(child)
	if _shapes.is_empty():
		return false
	flap.tune("body_front_only", 1.0)
	flap.tune("body_band", 0.06)
	flap.tune("body_thickness", 0.022)
	flap.tune("body_friction_static", 0.85)
	flap.tune("body_friction_kinetic", 0.52)
	return flap.set_body(_pose(rack), _triangles)


func _add(node: CollisionShape3D) -> void:
	var cap := node.shape as CapsuleShape3D
	if cap == null or node.disabled:
		return
	var skin := CapsuleMesh.new()
	skin.radial_segments = 8
	skin.rings = 2
	skin.radius = cap.radius
	skin.height = cap.height
	var arrays := skin.get_mesh_arrays()
	_shapes.append(node)
	_vertices.append(arrays[Mesh.ARRAY_VERTEX])
	for id: int in arrays[Mesh.ARRAY_INDEX]:
		_triangles.append(id + _count)
	_count += _vertices.back().size()


func _pose(rack: Rack) -> PackedVector3Array:
	var points := PackedVector3Array()
	var local := _flap.global_transform.affine_inverse()
	for i in _shapes.size():
		var pose := local * _shapes[i].global_transform
		var part := pose * _vertices[i]
		if _roller and rack.failed:
			# The shader translates each stripe with its point on the roller.
			for k in part.size():
				part[k] = rack.roller_local(part[k])
		points.append_array(part)
	return points


func step(dt: float, rack: Rack) -> bool:
	if not is_instance_valid(_flap):
		return false
	contacts = _flap.body_contacts()
	_left -= dt
	if _left <= 0.0 or not is_instance_valid(_actor) or not _actor.is_inside_tree() \
			or _shapes.any(func(s): return not is_instance_valid(s) or not s.is_inside_tree()):
		_release()
		_flap.clear_body()
		return false
	_flap.move_body(_pose(rack))
	if not _tried and _left > 0.50:
		_snag(rack)
	if not _caught.is_empty():
		_ride(dt, rack)
	return true


## A handful of frayed ends can stick to a sleeve or boot. Carry their
## contact points with that limb, never the permanently stitched vertices.
func _snag(rack: Rack) -> void:
	var points := _flap.points_now()
	var origin := Vector3(0, -0.54, 1.21) if _roller else Vector3.ZERO
	for id in _edge:
		var p := points[id]
		var world := _flap.to_global(p + rack.displacement(p.x, 1.0) if _roller else p)
		var best := 0.064
		var limb: CollisionShape3D
		for shape in _shapes:
			var cap := shape.shape as CapsuleShape3D
			var half := shape.global_basis.y * (0.5 * cap.height - cap.radius)
			var offset := world - shape.global_position
			var gap := offset.distance_to(Geometry3D.get_closest_point_to_segment(offset, -half, half)) - cap.radius
			if gap < best:
				limb = shape
				best = gap
		if limb:
			var start := _flap.start_points()[id]
			var seam := Vector3(start.x, origin.y, origin.z)
			_caught[id] = [limb, limb.to_local(world), seam, start.distance_to(seam) * 1.12]
	if not _caught.is_empty():
		_tried = true
		var held: Array[int] = []
		held.assign(_caught.keys())
		_flap.hold_on(held)


func _ride(dt: float, rack: Rack) -> void:
	_held += dt
	var points := _flap.points_now()
	var free := {}
	for id: int in _caught:
		var pin: Array = _caught[id]
		var p := _flap.to_local(pin[0].to_global(pin[1]))
		if _roller:
			p = rack.roller_local(p)
		if _held > 0.22 or p.distance_to(pin[2]) > pin[3]:
			free[id] = true
		else:
			points[id] = p
	if not free.is_empty():
		_flap.release(free)
		for id in free:
			_caught.erase(id)
	if not _caught.is_empty():
		_flap.move_held(PackedInt32Array(_caught.keys()), points)
		contacts += _caught.size()


func _release() -> void:
	if not _caught.is_empty():
		_flap.release(_caught)
		_caught.clear()
