extends TestCase
var world: Node3D

func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(300, 1, 300)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)

func after_each() -> void:
	world.queue_free()
	await physics_frames(2)

func _count(n: Node, acc: Dictionary) -> void:
	acc[n.get_class()] = int(acc.get(n.get_class(), 0)) + 1
	for c in n.get_children(true):
		_count(c, acc)

func test_probe() -> void:
	var man := HumanBody.new()
	man.name = "P"
	man.rng_seed = 3
	man.has_gun = false
	world.add_child(man)
	await physics_frames(30)
	var acc := {}
	_count(man._rig, acc)
	print("rig subtree: ", acc)
	for mi in man._rig.find_children("*", "MeshInstance3D", true, false):
		print("  mesh ", man._rig.get_path_to(mi), " vis=", mi.visible, " tree_vis=", mi.is_visible_in_tree(), " notify=", mi.is_transform_notification_enabled())
	for mi in man._rig.find_children("*", "Node3D", true, false):
		if mi.get_class() == "Node3D" and mi.get_child_count() == 0:
			print("  leaf node3d ", man._rig.get_path_to(mi))
	print("pivots: ", man.pivots.size(), " parts: ", man.parts.size(), " parked: ", man.parts_parked)
	var piv: Node3D = man.pivots[&"chest"]
	var acc2 := {}
	_count(piv, acc2)
	print("chest subtree: ", acc2)
	# micro: set every pivot's quaternion then read every part's global transform, N times
	var N := 2000
	var qs := []
	for sid in man.pivots:
		qs.append((man.pivots[sid] as Node3D).quaternion)
	var t := Time.get_ticks_usec()
	for k in N:
		var i := 0
		for sid in man.pivots:
			(man.pivots[sid] as Node3D).quaternion = qs[i]
			i += 1
	var t_set := Time.get_ticks_usec() - t
	t = Time.get_ticks_usec()
	for k in N:
		var i := 0
		for sid in man.pivots:
			(man.pivots[sid] as Node3D).quaternion = qs[i]
			i += 1
		for sid in man.parts:
			var _g: Transform3D = (man.parts[sid] as Node3D).global_transform
	var t_setread := Time.get_ticks_usec() - t
	t = Time.get_ticks_usec()
	for k in N:
		man._rig.rotation.x = 0.0
		man._rig.position.y = man._rig.position.y
		for sid in man.parts:
			var _g: Transform3D = (man.parts[sid] as Node3D).global_transform
	var t_rig := Time.get_ticks_usec() - t
	t = Time.get_ticks_usec()
	for k in N:
		for sid in man.parts:
			var _g: Transform3D = (man.parts[sid] as Node3D).global_transform
	var t_read := Time.get_ticks_usec() - t
	print("per man-tick us: set all pivots %.1f, set+read parts %.1f, rig set+read %.1f, read only %.1f" % [
		float(t_set) / N, float(t_setread) / N, float(t_rig) / N, float(t_read) / N])
	t = Time.get_ticks_usec()
	for k in N:
		man._place_rig(1.0 / 60.0, false)
	print("place_rig us: %.1f" % (float(Time.get_ticks_usec() - t) / N))
	t = Time.get_ticks_usec()
	for k in N:
		man._foot_height()
	print("foot_height us: %.1f" % (float(Time.get_ticks_usec() - t) / N))
	check(true, "")
