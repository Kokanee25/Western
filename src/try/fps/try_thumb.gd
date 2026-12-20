class_name TryThumb
## ChatGPT's reshaped thumb for Harlan's right hand (the playable first-person project, `chatgpt/fps-1`
## in the private Studio; made by ChatGPT, ported here for #2091 behind `try fps`): the last two joints
## slimmed, the pad and the nail's bed shaped, a crease cut at the joint and the skin's weights
## sharpened about it. Works on the game's own cut arm (HeldHand.source: hand space, the finger bones'
## frames +Y back along the bone), so no private file is read here; the numbers (millimetres in the
## last thumb bone's frame) are ChatGPT's. Returns a new mesh; the shared one is left as it was.
extends RefCounted

static var _made := {}


static func reshaped(mesh: ArrayMesh, names: Array, rests: Dictionary, side: String) -> ArrayMesh:
	if mesh == null or mesh.get_surface_count() == 0:
		return mesh
	var first := names.find("finger_thumb_%s_0" % side)
	var last_name := "finger_thumb_%s_2" % side
	if first < 0 or not rests.has(last_name):
		return mesh
	var key := mesh.get_instance_id()
	if _made.has(key) and is_instance_valid(_made[key][0]) and _made[key][0] == mesh:
		return _made[key][1]
	var arrays := mesh.surface_get_arrays(0)
	if arrays[Mesh.ARRAY_BONES] == null:
		return mesh
	var verts: PackedVector3Array = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = (arrays[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).duplicate()
	var old_norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var norms := old_norms.duplicate()
	var per := joints.size() / maxi(verts.size(), 1)
	if per < 1 or weights.size() != joints.size():
		return mesh
	# The thumb's three bones are the last three of a side's names, in order.
	var thumb := func(j: int, from: int) -> bool: return j >= first + from and j < first + 3
	var rest: Transform3D = rests[last_name]
	var inv := rest.affine_inverse()
	for k in verts.size():
		var amount := 0.0
		var small := 0.0
		for i in per:
			var j := per * k + i
			if thumb.call(joints[j], 0):
				amount += weights[j]
			if thumb.call(joints[j], 1):
				small += weights[j]
		if amount < 0.001:
			continue
		var local: Vector3 = inv * verts[k] * 1000.0
		var y := local.y
		var a := smoothstep(0.20, 0.92, amount) * (1.0 - smoothstep(16.0, 44.0, y))
		if a <= 0.0:
			continue
		var ridge := exp(-pow((y - 0.8) / 3.8, 2.0))
		var web := smoothstep(18.0, 29.0, y)
		var centre := Vector3(0.0, y, lerpf(1.4, 5.6, 1.0 - smoothstep(-15.0, -1.0, y)))
		var scale_x := 1.0 - a * (0.174 - 0.017 * ridge - 0.053 * web)
		var scale_z := 1.0 - a * (0.172 - 0.026 * ridge - 0.033 * web)
		var scale_y := 1.0 - a * 0.095 * (1.0 - smoothstep(-8.0, 0.0, y))
		var n: Vector3 = inv.basis * old_norms[k]
		var shape := centre + (local - centre) * Vector3(scale_x, 1.0, scale_z)
		shape.y *= scale_y
		var tip := 1.0 - smoothstep(-24.0, -4.0, y)
		shape.z -= a * (3.55 * tip + 1.1 * exp(-pow((y - 5.0) / 9.0, 2.0)))
		var nail := (1.0 - smoothstep(5.5, 9.0, absf(local.x))) * (1.0 - smoothstep(-16.0, -8.0, y)) \
				* smoothstep(0.20, 0.83, -n.z)
		shape.z -= nail * 0.48
		n = n.lerp(Vector3(local.x * 0.045, -0.05, -1.0).normalized(), nail * 0.65).normalized()
		var crease := exp(-pow((y + 2.7) / 1.45, 2.0))
		shape -= n * crease * 0.56 * a
		verts[k] = rest * (shape * 0.001)
		var bend := 0.32 * a * crease * (y + 2.7)
		norms[k] = (rest.basis * (n / Vector3(scale_x, scale_y, scale_z) - Vector3.UP * bend)).normalized()
		var total := 0.0
		for i in per:
			var j := per * k + i
			if thumb.call(joints[j], 0):
				var w := weights[j] / amount
				weights[j] = lerpf(w, pow(w, 2.15), a * smoothstep(0.0, 0.65, small))
				total += weights[j]
		if total > 0.0001:
			for i in per:
				var j := per * k + i
				if thumb.call(joints[j], 0):
					weights[j] *= amount / total
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var fresh := ArrayMesh.new()
	var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0
	fresh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	fresh.surface_set_material(0, mesh.surface_get_material(0))
	_made[key] = [mesh, fresh]
	return fresh
