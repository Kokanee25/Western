extends RefCounted
## Permanent marks live in the weave's coordinates. They stay on the same
## stripe as it tears, folds, and is restored from a save.
const LIMIT := 32
const Rack := preload("res://src/art/awning_rack.gd")
var shots := PackedVector4Array()
var _materials: Array[ShaderMaterial] = []
var _sheets: Array[MeshInstance3D] = []


## One spreading fire front per bay. The weave carries heat faster across
## the stripes. Its ragged burnt edge is shared by contact and shading.
var source := Vector2.ZERO
var radius := 0.0
var burning := false
var _wet := 0.0
var _check := 0.0
var _look: FireLook
const PATCHES := 12
var _rim := PackedVector3Array()
const ASH := 3.8


func bind(sheet: MeshInstance3D) -> void:
	_sheets.append(sheet)
	var material := sheet.material_override as ShaderMaterial
	_materials.append(material)
	if radius > 0.0:
		_scorch()
	if not shots.is_empty():
		_upload()


func _upload() -> void:
	var table := shots.duplicate()
	table.resize(LIMIT)
	for m in _materials:
		m.set_shader_parameter(&"holes", table)
		m.set_shader_parameter(&"hole_count", shots.size())


static func metres(uv: Vector2) -> Vector2:
	return Vector2(uv.x * 2.98, minf(uv.y, 1.0) * 1.33 + maxf(0.0, uv.y - 1.0) * 0.34)


func puncture(uv: Vector2, diameter: float) -> void:
	if gone(uv):
		return
	var p := metres(uv)
	for hole in shots:
		if p.distance_squared_to(Vector2(hole.x, hole.y)) < hole.z * hole.z:
			return
	if shots.size() >= LIMIT:
		shots.remove_at(0)
	shots.append(Vector4(p.x, p.y, clampf(diameter * 1.15, 0.006, 0.025), 0.0))
	_upload()


## The bullet's actual unobstructed leg, in the frame. Test both faces of
## each triangle, including the valance and loose flaps. No extra solid body.
func trace(a: Vector3, b: Vector3, diameter: float, rack: Rack) -> Vector2:
	if AABB(Vector3(-1.7, -2.7, -0.8), Vector3(3.4, 3.0, 2.6)).intersects_segment(a, b) == null:
		return Vector2.INF
	var nearest := Vector2.INF
	var distance := INF
	for sheet in _sheets:
		var arrays := sheet.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var loose := sheet != _sheets[0]
		var end := 0.0
		if loose:
			end = sheet.material_override.get_shader_parameter(&"roller_end")
		if rack.failed:
			for i in points.size():
				var reach := end if loose else minf(uv[i].y, 1.0)
				points[i] += rack.displacement((uv[i].x - 0.5) * 2.98, reach)
		# Restored scraps are unindexed.
		for i in range(0, points.size() if ids.is_empty() else ids.size(), 3):
			var j := i if ids.is_empty() else ids[i]
			var k := i + 1 if ids.is_empty() else ids[i + 1]
			var l := i + 2 if ids.is_empty() else ids[i + 2]
			var hit = Geometry3D.segment_intersects_triangle(a, b, points[j], points[k], points[l])
			if hit != null:
				var w := Geometry3D.get_triangle_barycentric_coords(hit, points[j], points[k], points[l])
				var mark := uv[j] * w.x + uv[k] * w.y + uv[l] * w.z
				if diameter > 0.0:
					puncture(mark, diameter)
				elif not gone(mark) and a.distance_squared_to(hit) < distance:
					nearest = mark
					distance = a.distance_squared_to(hit)
	return nearest


func ignite(uv: Vector2) -> void:
	if burning or radius >= ASH or _wet > 0.0:
		return
	if radius == 0.0:
		source = uv.clamp(Vector2.ZERO, Vector2.ONE)
		radius = 0.035
	burning = true
	_check = 0.0
	_scorch()


func douse(at: Vector3, reach: float, litres: float) -> void:
	if not burning or litres <= 0.0:
		return
	for point in _rim:
		if at.distance_to(point) <= reach:
			_wet = 5.0
			stop()
			_scorch()
			return


## A bucket can meet the burning edge before the water lands on a solid.
func splash(a: Vector3, b: Vector3, litres: float) -> Vector3:
	if burning and litres > 0.0:
		for point in _rim:
			var near := Geometry3D.get_closest_point_to_segment(point, a, b)
			if near.distance_squared_to(point) < 0.16 * 0.16:
				douse(near, 0.16, litres)
				return near
	return Vector3.INF


func stop() -> void:
	burning = false
	if is_instance_valid(_look):
		for i in PATCHES:
			_look.drop_fire([get_instance_id(), i])
	_look = null


func _scorch() -> void:
	var p := metres(source)
	var front := Vector4(p.x, p.y, radius, float(burning))
	for m in _materials:
		m.set_shader_parameter(&"scorch", front)


func gone(uv: Vector2) -> bool:
	if radius <= 0.0:
		return false
	var p := metres(uv)
	var d := (p - metres(source)) * Vector2(0.89, 1.26)
	return d.length() + _teeth(p) < radius


func _teeth(p: Vector2) -> float:
	var teeth := sin(17.0 * p.x + 8.0 * p.y) * sin(21.0 * p.y) * 0.047 + sin(61.0 * p.x) * 0.013
	return teeth * smoothstep(0.0, 0.24, radius)


func step(bay: Node, dt: float) -> void:
	if radius >= ASH:
		return
	_wet = maxf(0.0, _wet - dt)
	_check -= dt
	if not burning:
		if _check > 0.0 or _wet > 0.0:
			return
		_check = 0.2
		var beam: StructureMember = bay.frame.get_parent()
		if beam.burning:
			ignite(Vector2(0.5, 0.04))
		else:
			var fire := FireSystem.find(bay.get_tree())
			if not fire or fire.get_world_3d() != bay.get_world_3d():
				return
			var hot := fire.fire_near(bay.frame.to_global(Vector3(0, -0.35, 0.6)), 1.75)
			if hot.count == 0:
				return
			var local: Vector3 = bay.rack.sheet_point(bay.frame.to_local(hot.at), 1.21)
			var uv := Vector2(0.5 + local.x / 2.98, local.z / 1.21).clamp(Vector2.ZERO, Vector2.ONE)
			if local.distance_to(Vector3((uv.x - 0.5) * 2.98, -bay.sag(uv.x, uv.y), uv.y * 1.21)) > 0.48:
				return
			ignite(uv)
	radius = minf(ASH, radius + dt * 0.24)
	if _check > 0.0 and radius < ASH:
		return
	_check = 0.05
	_scorch()
	_update_label(bay)
	# Follow the surviving rim, not the centre of the hole.
	_rim.clear()
	var centre := metres(source)
	var patches := PATCHES if radius > 0.15 else 4
	if DisplayServer.get_name() != "headless" and not is_instance_valid(_look):
		_look = FireLook.of(bay)
	for i in patches:
		var angle := TAU * i / patches
		var dir := Vector2.from_angle(angle) / Vector2(0.89, 1.26)
		var tip := centre + dir * radius
		for j in 2:
			tip = centre + dir * (radius - _teeth(tip))
		var key := [get_instance_id(), i]
		if tip.x < 0.0 or tip.x > 2.98 or tip.y < 0.0 or tip.y > 1.67:
			if is_instance_valid(_look):
				_look.drop_fire(key)
			continue
		var u := tip.x / 2.98
		var t := minf(1.0, tip.y / 1.33)
		var pos := Vector3(tip.x - 1.49, -bay.sag(u, t) - maxf(0.0, tip.y - 1.33), 1.21 * t)
		var foot: Vector3 = bay.frame.to_global(pos + bay.rack.displacement(pos.x, t))
		_rim.append(foot)
		if is_instance_valid(_look):
			var tangent := Vector3(-dir.y, -0.4 * dir.x, dir.x).normalized()
			var height := (0.235 + 0.12 * sin(3.9 * i + radius * 11.0)) * smoothstep(0.0, 0.18, radius)
			_look.set_fire(key, {"kind": FireLook.Kind.BOARD, "fuel": FireLook.Fuel.CLOTH,
					"at": foot, "along": tangent * minf(radius * 0.14, 0.083),
					"heat": 0.77, "height": maxf(height, 0.09), "smoke": 0.06, "smoke_top": 1.8})
	if _rim.is_empty():
		radius = ASH
		stop()
		_scorch()
		_update_label(bay)


func _update_label(bay: Node) -> void:
	for label in bay.frame.get_node("Roller").get_children():
		if label is Label3D:
			label.visible = not gone(Vector2(0.5, 1.4))


func save(state: Dictionary) -> void:
	if not shots.is_empty():
		state.shots = shots.duplicate()
	if radius > 0.0:
		state.fire = Vector4(source.x, source.y, radius, float(burning))


func restore(bay: Node, state: Dictionary) -> void:
	var holes = state.get("shots")
	if holes is PackedVector4Array and holes.size() <= LIMIT:
		for p: Vector4 in holes:
			if p.is_finite() and p.x >= 0 and p.x <= 2.98 and p.y >= 0 and p.y <= 1.67 and p.z > 0 and p.z <= 0.026:
				shots.append(p)
		_upload()
	var fire = state.get("fire")
	if fire is Vector4 and fire.is_finite() and fire.z > 0 and fire.z <= ASH:
		source = Vector2(fire.x, fire.y).clamp(Vector2.ZERO, Vector2.ONE)
		radius = fire.z
		burning = fire.w == 1.0 and radius < ASH
		_scorch()
		_update_label(bay)
