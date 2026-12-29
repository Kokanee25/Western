extends Area3D
## A tensioned sheet between a wall and a roller. UV.y = 0 and 1
## are the two fixed seams. Anything beyond the roller is the valance.
## A fall stretches the sheet, then splits out two independently pinned
## flaps. Keep the ordinary floor and body collisions throughout the fall.
signal ripped(point: Vector3, absorbed_joules: float)

const WIDTH := 2.98
const DEPTH := 1.21
const DROP := 0.54
const COLUMNS := 96
const ROWS := 9
const SEAM := 4
const TRAVEL := 0.32
const PLAYER_KG := 80.0

var rack := preload("res://src/art/awning_rack.gd").new()
var frame: Node3D
var cover: MeshInstance3D
var cloth: ShaderMaterial
var cuts: Array[Vector2i] = []
var _depths := PackedFloat32Array()
var beam_id: String
var absorbed := 0.0
var stretch := 0.0
var _hit := Vector2.ZERO
var _load: Node3D
var _passed := {}
var _angular_speed := 0.0
var _set_angle := 0.0
var _entry_speed := 0.0


func fit(sheet: MeshInstance3D) -> void:
	name = "CanvasContact"
	cover = sheet
	frame = sheet.get_parent()
	# The three bays share the original mesh and dye. Give this one
	# independent strain, cut indices and a sensor in unscaled metres.
	cloth = cover.material_override.duplicate()
	cloth.set_shader_parameter(&"wind", true)
	rack.bind(cloth)
	cover.material_override = cloth
	cover.extra_cull_margin = 1.4
	collision_layer = 0
	collision_mask = Layers.RAGDOLL | Layers.WORLD
	monitorable = false
	var box := BoxShape3D.new()
	box.size = Vector3(WIDTH + 0.4, 3.1, DEPTH * frame.scale.z + 0.5)
	var sensor := CollisionShape3D.new()
	sensor.shape = box
	sensor.position = Vector3(0, 0.42, DEPTH * frame.scale.z * 0.5)
	add_child(sensor)
	scale.z = 1.0 / frame.scale.z
	frame.add_child(self)
	beam_id = String(frame.get_parent().member_id)
	add_to_group(&"occidental_awnings")


## A bed save keeps only the permanent bend and the torn strips, in order.
## The supporting member supplies a stable ID regardless of scene order.
func save_dict() -> Dictionary:
	if cuts.is_empty() or frame.get_parent().broken:
		return {}
	return {"cuts": cuts.duplicate(), "depths": _depths.duplicate(), "angle": _set_angle, "mounts": rack.failed}


func load_dict(state: Dictionary) -> void:
	if not cuts.is_empty() or frame.get_parent().broken:
		return
	var spans = state.get("cuts")
	var depths = state.get("depths")
	if not spans is Array or not depths is PackedFloat32Array or spans.size() != depths.size():
		return
	if spans.size() > COLUMNS:
		return
	for i in spans.size():
		if not spans[i] is Vector2i or not (depths[i] >= 0.0 and depths[i] <= 1.0):
			continue
		var cut: Vector2i = spans[i]
		if cut.x < 0 or cut.y > COLUMNS or cut.x >= cut.y:
			continue
		if cuts.any(func(old: Vector2i) -> bool: return old.x < cut.y and old.y > cut.x):
			continue
		_detach(cut, depths[i], true)
	if not cuts.is_empty() and state.get("mounts") is int and state.mounts in [1, 2, 3]:
		rack.restore(state.mounts)
	var angle = state.get("angle")
	if not cuts.is_empty() and angle is float and is_finite(angle):
		_set_angle = clampf(angle, 0.0, 0.32)
		frame.rotation.x = _set_angle


func _physics_process(delta: float) -> void:
	if frame.get_parent() is StructureMember and frame.get_parent().broken:
		frame.hide()
		monitoring = false
		set_physics_process(false)
		return
	rack.step(delta)
	if not is_instance_valid(_load) and stretch > 0.0:
		stretch = move_toward(stretch, 0.0, delta * 2.45)
		cloth.set_shader_parameter(&"strain", stretch)
	if is_instance_valid(_load):
		_pull(delta)
	elif has_overlapping_bodies():
		var near := {}
		for body in get_overlapping_bodies():
			var actor: Node3D
			var foot: Vector3
			var velocity: Vector3
			if body is Player:
				actor = body
				foot = actor.global_position
				velocity = body.velocity
				# A player can climb back above the sheet while the capsule
				# is still inside the broad sensor. Re-arm once both feet clear.
				if _passed.has(actor) and _gap(rack.sheet_point(frame.to_local(foot), DEPTH)) > 0.20:
					_passed.erase(actor)
			elif body is RigidBody3D and body.collision_layer & Layers.RAGDOLL:
				if not body.has_meta(&"human_body"):
					continue
				var person := body.get_meta(&"human_body") as HumanBody
				if not person or not person.limp:
					continue
				actor = person
				foot = _lowest(body)
				velocity = body.linear_velocity
			else:
				continue
			near[actor] = true
			if _passed.has(actor) or velocity.y >= -0.15:
				continue
			# Sweep the leading point so a fast body cannot skip the fabric.
			var p := rack.sheet_point(frame.to_local(foot), DEPTH)
			var prev := rack.sheet_point(frame.to_local(foot - velocity * delta), DEPTH)
			var a := _gap(prev)
			var b := _gap(p)
			if a < -0.055 or b > 0.0 or b >= a:
				continue
			var at := prev.lerp(p, clampf(a / (a - b), 0.0, 1.0))
			if absf(at.x) >= WIDTH * 0.5 or at.z <= 0.0 or at.z >= DEPTH:
				continue
			if actor is HumanBody:
				# A hand can touch first. Bias the load towards the torso.
				var pelvis := rack.sheet_point(frame.to_local((actor as HumanBody).parts.pelvis.global_position), DEPTH)
				at.x = clampf(move_toward(at.x, pelvis.x, 0.26), -WIDTH * 0.499, WIDTH * 0.499)
			_passed[actor] = true
			if open_at(at.x):
				continue
			_load = actor
			_hit = Vector2(at.x / WIDTH + 0.5, at.z / DEPTH)
			_entry_speed = -velocity.y
			absorbed = 0.0
			cloth.set_shader_parameter(&"impact", _hit)
			_pull(delta)
			break
		for actor in _passed.keys():
			if not near.has(actor):
				_passed.erase(actor)
	else:
		_passed.clear()
	# The roller and lettering travel with both arms. A hard hit leaves
	# a permanent bend. Rotation about the beam keeps its upper seam fixed.
	var angle := frame.rotation.x
	if absf(angle - _set_angle) + absf(_angular_speed) > 0.0001 or stretch > 0.0:
		var dt := minf(delta, 1.0 / 30.0)
		_angular_speed += ((_set_angle + stretch * 0.35 - angle) * 215.0 - _angular_speed * 13.0) * dt
		frame.rotation.x += _angular_speed * dt


static func _lowest(part: RigidBody3D) -> Vector3:
	var low := part.global_position
	for node in part.get_children():
		if node is CollisionShape3D and node.shape is CapsuleShape3D:
			var cap := node.shape as CapsuleShape3D
			var axis: Vector3 = node.global_basis.y
			var p: Vector3 = node.global_position - axis * signf(axis.y) * (cap.height * 0.5 - cap.radius)
			p.y -= cap.radius
			if p.y < low.y:
				low = p
	return low


static func _gap(p: Vector3) -> float:
	return p.y + sag(p.x / WIDTH + 0.5, clampf(p.z / DEPTH, 0.0, 1.0))


static func sag(u: float, t: float) -> float:
	return DROP * t + sin(PI * t) * (0.065 + 0.016 * sin(u * TAU * 8.0) + 0.012 * sin(43.0 * u))


func open_at(x: float) -> bool:
	var column := floori((x / WIDTH + 0.5) * COLUMNS)
	for cut in cuts:
		if column >= cut.x and column < cut.y:
			return true
	return false


## Spring and damper along the fall. Share a single impulse across the
## entire ragdoll, never one full body impulse per overlapping limb.
func _pull(delta: float) -> void:
	var mass := PLAYER_KG
	var speed := 0.0
	if _load is Player:
		speed = -_load.velocity.y
	elif _load is HumanBody and _load.limp:
		mass = 0.0
		for rb in _load.parts.values():
			if rb is RigidBody3D:
				mass += rb.mass
				speed -= rb.mass * rb.linear_velocity.y
		speed /= maxf(0.01, mass)
	if speed <= 0.0 or mass <= 0.0:
		_load = null
		return
	var dt := minf(delta, (TRAVEL - stretch) / speed)
	stretch = minf(TRAVEL, stretch + speed * dt)
	var impulse := (2600.0 * stretch + 220.0 * speed) * dt
	var dv := minf(speed * 0.72, impulse / mass)
	if _load is Player:
		_load.velocity.y += dv
	else:
		for rb in _load.parts.values():
			if rb is RigidBody3D:
				rb.apply_central_impulse(Vector3.UP * dv * rb.mass)
	absorbed += mass * dv * (speed - 0.5 * dv)
	cloth.set_shader_parameter(&"strain", stretch)
	if stretch >= TRAVEL - 0.00001:
		var at := Vector3((_hit.x - 0.5) * WIDTH, -DROP * _hit.y, DEPTH * _hit.y)
		at.y -= _gap(at)
		at += rack.displacement(at.x, _hit.y)
		rack.strike(_hit, absorbed)
		_split()
		_set_angle = minf(0.32, _set_angle + 0.022 * maxf(0.0, _entry_speed - 2.4))
		_angular_speed += minf(_entry_speed * 0.28, 3.0)
		_load = null
		ripped.emit(frame.to_global(at), absorbed)


## Cut along the weave. Reuse the original triangles on both sides
## of a ragged cross-cut, so stripes follow the cloth as it falls.
func _split() -> void:
	var column := floori(_hit.x * COLUMNS)
	var half := clampi(roundi(11.0 + _entry_speed), 13, 22)
	var cut := Vector2i(maxi(0, column - half), mini(COLUMNS, column + half))
	for old in cuts:
		if old.y <= column:
			cut.x = maxi(cut.x, old.y)
		elif old.x >= column:
			cut.y = mini(cut.y, old.x)
	_detach(cut, _hit.y, false)


func _detach(cut: Vector2i, depth: float, settled: bool) -> void:
	cuts.append(cut)
	_depths.append(depth)
	var arrays := cover.mesh.surface_get_arrays(0)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var kept := PackedInt32Array()
	var torn := [PackedInt32Array(), PackedInt32Array()]
	for i in range(0, indices.size(), 3):
		var centre := (uv[indices[i]] + uv[indices[i + 1]] + uv[indices[i + 2]]) / 3.0
		var x := floori(centre.x * COLUMNS)
		if centre.y >= 1.0 or x < cut.x or x >= cut.y:
			kept.append_array(indices.slice(i, i + 3))
		else:
			torn[int(centre.y * ROWS >= SEAM)].append_array(indices.slice(i, i + 3))
	arrays[Mesh.ARRAY_INDEX] = kept
	# The exposed bias curls down between the two stitched seams.
	# Leave its UVs in place so the stripes follow the ragged edge.
	var original: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var vertices := original.duplicate()
	for i in vertices.size():
		var u := roundi(uv[i].x * COLUMNS)
		if uv[i].y >= 1.0 or (u != cut.x and u != cut.y):
			continue
		var v := roundi(uv[i].y * ROWS)
		var pull: float = sin(PI * uv[i].y) * (0.5 + 0.5 * sin(2.5 * v + u))
		vertices[i].x += (1.0 if u == cut.x else -1.0) * pull * 0.10
		vertices[i].y -= pull * 0.16
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var remaining := ArrayMesh.new()
	remaining.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	cover.mesh = remaining
	arrays[Mesh.ARRAY_VERTEX] = original
	for side in 2:
		_flap(arrays, torn[side], side, settled, cut, depth)


## Redistribute the rows on either side of a continuous cross-cut. Both
## halves use the identical boundary and weave coordinates at release.
static func rip_depth(column: int, cut: Vector2i, depth: float) -> float:
	var f := float(column - cut.x) / (cut.y - cut.x)
	var phase := cut.x * 0.73 + cut.y * 0.41 + depth * 8.3
	var run := 0.095 * sin(f * 5.8 + phase) + 0.049 * sin(0.69 * column + phase)
	var tooth := 0.019 * sin(2.67 * column + 3.0 * phase)
	return clampf(depth, 0.3, 0.7) + run + tooth


func _flap(arrays: Array, indices: PackedInt32Array, side: int, settled: bool,
		cut: Vector2i, depth: float) -> void:
	var points := PackedVector3Array()
	var tex := PackedVector2Array()
	var triangles := PackedInt32Array()
	var pins: Array[int] = []
	var remap := {}
	var fringe: Array[int] = []
	for id in indices:
		var coord: Vector2 = arrays[Mesh.ARRAY_TEX_UV][id]
		# SurfaceTool may split a position for normals. Weld by grid cell.
		var cell := Vector2i(roundi(coord.x * COLUMNS), roundi(coord.y * ROWS))
		if not remap.has(cell):
			if cell.y == side * ROWS:
				pins.append(points.size())
			if cell.y == SEAM:
				fringe.append(points.size())
			var seam := rip_depth(cell.x, cut, depth)
			if side == 0:
				coord.y = seam * cell.y / SEAM
			else:
				coord.y = lerpf(seam, 1.0, float(cell.y - SEAM) / (ROWS - SEAM))
			remap[cell] = points.size()
			# Start in the stretched position seen on the last intact frame.
			var p: Vector3 = arrays[Mesh.ARRAY_VERTEX][id]
			p.y = -sag(coord.x, coord.y)
			p.z = coord.y * DEPTH
			var offset := (coord - _hit) * Vector2(4.5, 1.8)
			p.y -= stretch * exp(-offset.length_squared()) * smoothstep(0.0, 0.43, sin(PI * coord.y))
			points.append(p)
			tex.append(coord)
		triangles.append(remap[cell])
	if pins.is_empty():
		return
	var fabric := cloth.duplicate() as ShaderMaterial
	rack.bind(fabric)
	fabric.set_shader_parameter(&"roller_end", float(side))
	fabric.set_shader_parameter(&"loose", true)
	fabric.set_shader_parameter(&"strain", 0.0)
	# Use the frame's coordinates as the solver's space. Both fixed
	# seams follow the rack even after it bends away from the balcony.
	var flap: SolverCloth
	if not settled:
		flap = SolverCloth.make(points, triangles, tex, fabric, 0.52,
				{"bend_stiffness": 0.045, "damping": 3.0, "floor_on": 0.0, "substeps": 5})
	if flap:
		frame.add_child(flap)
		flap.hold_on(pins)
		flap.rest_speed = 0.04
		flap.core.add_velocity(Vector3.DOWN * minf(4.0, _entry_speed * 0.8))
		flap.mesh_instance.visibility_range_end = cover.visibility_range_end
		flap.mesh_instance.extra_cull_margin = 1.4
	else:
		# After sleep, or without the native solver, hang the flaps from
		# their seams with wind and no second impact.
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for id in points.size():
			var length: float = absf(tex[id].y - side) * sqrt(DEPTH * DEPTH + DROP * DROP)
			var fold := length * (0.07 * sin(47.0 * tex[id].x) + 0.042 * sin(89.0 * tex[id].x))
			points[id] = Vector3(points[id].x, -side * DROP - length, side * DEPTH + fold)
		for id in triangles:
			st.set_uv(tex[id])
			st.add_vertex(points[id])
		st.generate_normals()
		var scrap := MeshInstance3D.new()
		scrap.name = ("WallFlap" if side == 0 else "RollerFlap") + str(cuts.size())
		scrap.mesh = st.commit()
		scrap.material_override = fabric
		scrap.visibility_range_end = cover.visibility_range_end
		scrap.extra_cull_margin = 1.4
		frame.add_child(scrap)
	var threads := preload("res://src/art/loose_threads.gd").new()
	threads.attach(frame, flap, fringe, tex, points, fabric, cut.x * 193 + cut.y * 3 + side)
