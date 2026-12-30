extends RefCounted
## #1870 (B, baked lightmaps): a member's lightmap layout, worked out from its box alone, so the plain box
## that's baked and the member's own drawn mesh share it: the six faces stacked in rows, each its long side
## along u, a texel of padding round it. Faces: +x -x +y -y +z -z.

const AXES := [[1, 2], [0, 2], [0, 1]]


static func layout(size: Vector3, density: float) -> Dictionary:
	var rows: Array = []
	var w := 0
	var h := 0
	for f in 6:
		var a: int = AXES[f >> 1][0]
		var c: int = AXES[f >> 1][1]
		if size[c] > size[a]:
			var t := a
			a = c
			c = t
		var nu := maxi(2, ceili(size[a] * density))
		var nv := maxi(2, ceili(size[c] * density))
		rows.append([a, c, h + 1, nu, nv])
		w = maxi(w, nu + 2)
		h += nv + 2
	return {"w": w, "h": h, "rows": rows, "size": size}


static func uv2(lay: Dictionary, p: Vector3, n: Vector3) -> Vector2:
	var a := n.abs()
	var axis := 0 if a.x >= a.y and a.x >= a.z else (1 if a.y >= a.z else 2)
	var r: Array = lay.rows[axis * 2 + (0 if n[axis] >= 0.0 else 1)]
	var s: Vector3 = lay.size
	var u := clampf(p[r[0]] / maxf(s[r[0]], 0.0001) + 0.5, 0.0, 1.0)
	var v := clampf(p[r[1]] / maxf(s[r[1]], 0.0001) + 0.5, 0.0, 1.0)
	return Vector2((1.0 + u * r[3]) / lay.w, (r[2] + v * r[4]) / lay.h)


## The plain box, with its layout.
static func box(size: Vector3, density: float) -> ArrayMesh:
	var lay := layout(size, density)
	var bm := BoxMesh.new()
	bm.size = size
	var arr := bm.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var out := PackedVector2Array()
	for i in v.size():
		out.append(uv2(lay, v[i], n[i]))
	arr[Mesh.ARRAY_TEX_UV2] = out
	arr[Mesh.ARRAY_TANGENT] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.lightmap_size_hint = Vector2i(lay.w, lay.h)
	return m


## A member's drawn mesh with the layout in UV2, what UV2 held moved to CUSTOM3 (scan_wood's cover).
## `xf`: the mesh's place in the member's space.
static func drawn(mesh: Mesh, xf: Transform3D, size: Vector3, density: float) -> ArrayMesh:
	var lay := layout(size, density)
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var was: Variant = arr[Mesh.ARRAY_TEX_UV2]
		var keep := PackedFloat32Array()
		keep.resize(v.size() * 2)
		var uv := PackedVector2Array()
		uv.resize(v.size())
		for i in v.size():
			if was is PackedVector2Array and (was as PackedVector2Array).size() == v.size():
				keep[i * 2] = was[i].x
				keep[i * 2 + 1] = was[i].y
			uv[i] = uv2(lay, xf * v[i], xf.basis * n[i])
		arr[Mesh.ARRAY_TEX_UV2] = uv
		arr[Mesh.ARRAY_CUSTOM3] = keep
		var fmt: int = mesh.surface_get_format(s) if mesh is ArrayMesh else 0
		var flags := Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT
		for c in 3:
			flags |= fmt & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS))
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(s) if mesh is ArrayMesh else Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
		out.surface_set_material(s, mesh.surface_get_material(s))
	return out
