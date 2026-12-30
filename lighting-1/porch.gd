extends RefCounted
## Broad, shadowless approximations of the sky and street seen from the porch.
## A fixed pool keeps the light count independent of the size of the town.
const PAIRS := 4
const UP := Vector3.UP
var _root := Node3D.new()
var _points: Array[Vector3] = []
var _normals: Array[Vector3] = []
var _assigned: Array[int] = []
var _gain: Array[float] = []
var _wanted: Array[int] = []
var _elapsed := 1.0


func _init(view: SubViewport, buildings: Dictionary) -> void:
	_root.name = "PorchLight"
	view.add_child(_root)
	for building: Node3D in buildings.values():
		if building is FalseFrontBuilding and building.has_method(&"light_openings"):
			_collect(building)
	for i in PAIRS:
		_assigned.append(-1)
		_gain.append(0.0)
		_spot(61.0, 5.9)
		_spot(61.0, 5.1)


func _collect(b: FalseFrontBuilding) -> void:
	for op: Dictionary in b.call(&"light_openings"):
		if op.wall != "front":
			continue
		var rect: Rect2 = op.rect
		var frame: Dictionary = op.get("frame", {})
		if frame.is_empty():
			frame = RoomLight._wall_frame(b, &"front")
		var local := (frame.origin as Vector3) + (frame.along as Vector3).normalized() * rect.get_center().x
		if local.y + rect.position.y > b.floor_top + 1.5:
			continue
		local.y = b.floor_top + 1.75
		var p := b.to_global(local)
		var duplicate := false
		for other in _points:
			if p.distance_squared_to(other) < 2.4 * 2.4:
				duplicate = true
				break
		if not duplicate:
			_points.append(p)
			_normals.append(-(b.global_basis * (frame.inward as Vector3)).normalized())


func _spot(angle: float, reach: float) -> void:
	var light := SpotLight3D.new()
	light.visible = false
	light.spot_angle = angle
	light.spot_range = reach
	# Sky and earth are broad sources. Keep the range cutoff but flatten
	# the inverse-power falloff so the closest posts don't glow.
	light.spot_attenuation = 0.2
	light.light_specular = 0.0
	light.light_volumetric_fog_energy = 0.0
	_root.add_child(light)


func _select(eye: Vector3) -> void:
	_wanted.clear()
	var scores: Array[float] = []
	for id in _points.size():
		var offset := eye - _points[id]
		if offset.dot(_normals[id]) < -1.0 or offset.length_squared() > 28.0 * 28.0:
			continue
		var score := offset.length_squared() * (0.85 if id in _assigned else 1.0)
		var at := scores.bsearch(score)
		if at < PAIRS:
			scores.insert(at, score)
			_wanted.insert(at, id)
			if scores.size() > PAIRS:
				scores.pop_back()
				_wanted.pop_back()


func update(cam: Camera3D, delta: float, strength: float, height: float, over: float) -> void:
	_elapsed += delta
	if _elapsed >= 0.15:
		_select(cam.global_position)
		_elapsed = 0.0
	var low := 1.0 - smoothstep(0.12, 0.7, height)
	for i in PAIRS:
		var sky := _root.get_child(i * 2) as SpotLight3D
		var sand := _root.get_child(i * 2 + 1) as SpotLight3D
		var id := _assigned[i]
		if id not in _wanted and _gain[i] == 0.0:
			id = -1
			for candidate in _wanted:
				if candidate not in _assigned:
					id = candidate
					break
			_assigned[i] = id
			if id >= 0:
				var p := _points[id]
				sky.global_position = p + _normals[id] * 3.55 + UP * 1.25
				sand.global_position = p + _normals[id] * 3.25 - UP * 1.55
				sky.look_at(p - UP * 0.65, UP)
				sand.look_at(p - UP * 0.5, UP)
		if id < 0:
			continue
		var dist := cam.global_position.distance_to(_points[id])
		var target := (1.0 - smoothstep(14.0, 28.0, dist)) if id in _wanted else 0.0
		_gain[i] = move_toward(_gain[i], target, delta * 4.0)
		var energy := _gain[i] * strength * (1.0 - RealLook.indoors)
		sky.visible = energy > 0.001
		sand.visible = sky.visible
		sky.light_color = Color("ccdefc").lerp(Color("edf5ff"), over)
		sand.light_color = Color("ffcf99").lerp(Color("ffb374"), low).lerp(Color("e6d6c2"), over)
		sky.light_energy = energy * lerpf(1.07 - low * 0.49, 1.32, over)
		sand.light_energy = energy * lerpf(0.68 - low * 0.27, 0.50, over)


func dispose() -> void:
	if is_instance_valid(_root):
		_root.visible = false
		_root.queue_free()
