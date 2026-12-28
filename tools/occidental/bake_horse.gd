extends SceneTree
## Rebuild the close meshes from the game's own bay, after importing horse.glb.
## Keep the skin slots, UV islands and separate removable tack. No changes
## to the skeleton, idle, hit shapes, or far meshes.
const DIR := "res://assets/creatures/horse/"


func _initialize() -> void:
	var model := (load(DIR + "horse.glb") as PackedScene).instantiate()
	for part: String in ["coat", "saddle", "saddlebags", "blanket"]:
		var piece := model.find_child(part, true, false) as MeshInstance3D
		assert(piece and piece.mesh.get_surface_count() == 1)
		var arrays := piece.mesh.surface_get_arrays(0)
		var count: int = arrays[Mesh.ARRAY_INDEX].size()
		for level in (2 if part == "coat" else 1):
			arrays = _divide(arrays, part == "coat")
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var path := DIR + "occidental_" + part + ".res"
		if ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error(path)
			quit(1)
			return
		print(part, " triangles ", count / 3, " -> ", arrays[Mesh.ARRAY_INDEX].size() / 3)
	model.free()
	quit()


## Area-weighted normals shared across UV seams. Project each midpoint
## towards the two endpoint tangent planes, limiting the bulge at the
## ears, fetlocks and the near edges of the saddle.
func _divide(src: Array, coat: bool) -> Array:
	var p: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = src[Mesh.ARRAY_TEX_UV]
	var bones: PackedInt32Array = src[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = src[Mesh.ARRAY_WEIGHTS]
	var indices: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	assert(bones.size() == 4 * p.size())
	var normals := _normals(p, indices)
	var mid := {}
	var out := PackedInt32Array()
	for i in range(0, indices.size(), 3):
		var cuts := []
		for j in 3:
			var a := indices[i + j]
			var b := indices[i + (j + 1) % 3]
			var key := Vector2i(mini(a, b), maxi(a, b))
			if not mid.has(key):
				mid[key] = p.size()
				var delta := p[b] - p[a]
				var na := normals[a]
				var nb := normals[b]
				var offset := (nb * nb.dot(delta) - na * na.dot(delta)) * 0.125
				p.append((p[a] + p[b]) * 0.5 + offset.limit_length(0.012 if coat else 0.004))
				uv.append((uv[a] + uv[b]) * 0.5)
				_blend(a, b, bones, weights)
			cuts.append(mid[key])
		for j in 3:
			out.append_array(PackedInt32Array([indices[i + j], cuts[j], cuts[(j + 2) % 3]]))
		out.append_array(PackedInt32Array(cuts))
	var result := []
	result.resize(Mesh.ARRAY_MAX)
	result[Mesh.ARRAY_VERTEX] = p
	result[Mesh.ARRAY_NORMAL] = _normals(p, out)
	result[Mesh.ARRAY_TEX_UV] = uv
	result[Mesh.ARRAY_BONES] = bones
	result[Mesh.ARRAY_WEIGHTS] = weights
	result[Mesh.ARRAY_INDEX] = out
	return result


func _normals(p: PackedVector3Array, indices: PackedInt32Array) -> PackedVector3Array:
	var buckets := {}
	for i in range(0, indices.size(), 3):
		var a := p[indices[i]]
		var n := (p[indices[i + 2]] - a).cross(p[indices[i + 1]] - a)
		for j in 3:
			var v := p[indices[i + j]]
			buckets[v] = buckets.get(v, Vector3.ZERO) + n
	var result := PackedVector3Array()
	for v in p:
		result.append(buckets.get(v, Vector3.UP).normalized())
	return result


func _blend(a: int, b: int, bones: PackedInt32Array, weights: PackedFloat32Array) -> void:
	var influence := {}
	for v: int in [a, b]:
		for j in 4:
			var k := v * 4 + j
			influence[bones[k]] = influence.get(bones[k], 0.0) + weights[k]
	var keys := influence.keys()
	keys.sort_custom(func(x, y): return influence[x] > influence[y])
	var total := 0.0
	for k in keys.slice(0, 4):
		total += influence[k]
	for j in 4:
		bones.append(keys[j] if j < keys.size() else 0)
		weights.append(influence[keys[j]] / total if j < keys.size() else 0.0)
