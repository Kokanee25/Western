extends TestCase
## A new grave's dressing (#2163, GraveDressing): the heap of spoil at its head, the hole's lip and the
## gravedigger's spade, drawn for the funeral in place of its stacked boxes.


func _bounds(mi: MeshInstance3D) -> AABB:
	return mi.mesh.get_aabb()


func test_the_heap_is_a_heap_of_its_size() -> void:
	var size := Vector3(1.7, 0.62, 2.7)
	var heap := GraveDressing.heap(size)
	var box := _bounds(heap)
	check(box.size.x <= size.x + 0.01 and box.size.z <= size.z + 0.01, "inside its footprint (%s)" % box.size)
	check(box.end.y > size.y * 0.8 and box.end.y < size.y + 0.1, "about its height (%.2f)" % box.end.y)
	check(box.position.y < 0.0, "its foot under the ground it stands on")
	# Its slopes at about the angle of repose: half-way out from the crest it is about half-way down.
	var arrays := heap.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var mid := 0.0
	var n := 0
	for v: Vector3 in verts:
		if absf(v.z) < 0.2 and absf(absf(v.x) - size.x * 0.25) < 0.04:
			mid += v.y
			n += 1
	check(n > 0 and mid / n > size.y * 0.3 and mid / n < size.y * 0.75, "a slope, not a dome or a spike (%.2f at half-way)" % (mid / maxi(n, 1)))
	heap.free()


func test_the_same_heap_every_run() -> void:
	var a := GraveDressing.heap(Vector3(1.7, 0.62, 2.7))
	var b := GraveDressing.heap(Vector3(1.7, 0.62, 2.7))
	var va: PackedVector3Array = a.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var vb: PackedVector3Array = b.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check(va == vb, "seeded: the same vertices")
	var c := GraveDressing.heap(Vector3(1.7, 0.62, 2.7), 7)
	check(c.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] != va, "another seed, another heap")
	a.free()
	b.free()
	c.free()


func test_the_lip_rings_the_hole_and_leaves_it_open() -> void:
	var rim := GraveDressing.rim(Vector2(2.3, 0.95))
	var box := _bounds(rim)
	check(box.size.x > 2.3 + 0.2 and box.size.z > 0.95 + 0.2, "wider than the hole (%s)" % box.size)
	check(box.end.y < 0.09, "a few centimetres high (%.3f)" % box.end.y)
	var inside := 0
	for v: Vector3 in (rim.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		if absf(v.x) < 1.15 - 0.01 and absf(v.z) < 0.475 - 0.01:
			inside += 1
	check(inside == 0, "nothing of it over the hole (%d)" % inside)
	rim.free()


func test_the_spade_stands_a_man_s_waist_high() -> void:
	var spade := GraveDressing.spade()
	check(spade.get_child_count() >= 5, "a blade, a shaft and its grip")
	var top := 0.0
	for c: Node in spade.get_children():
		top = maxf(top, (c as MeshInstance3D).position.y)
	check(top > 0.9 and top < 1.25, "its grip about a metre up (%.2f)" % top)
	spade.free()
