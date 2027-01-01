extends RefCounted
## For look_cost.gd's `--stage=` (#2312): the New Occidental's awnings put in a state before a place is drawn or
## measured, by the place's name: "...shot" balls through the first, "...torn" forty kilos through the middle one,
## "...alight" the last burning for ALIGHT seconds, "...down" the middle one's beam broken. Each adds to the last.
## Untyped where it touches game classes (look_cost's reason).

const ALIGHT := 9.0


func stage(tree: SceneTree, place: String) -> void:
	var b: Node3D = tree.root.find_child("Building_saloon", true, false)
	var aws: Array = b.get_meta(&"thin_cloths", []) if b else []
	if aws.is_empty():
		push_error("stage_awnings: no awnings on %s" % b)
		return
	if place.ends_with("shot"):
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for k in 14:
			var aw = aws[0]
			var p: Vector3 = aw.global_transform * aw.surface(rng.randf_range(0.3, aw.length - 0.3), rng.randf_range(0.3, aw.slope + 0.1))
			aw.take_ball(p + Vector3(0.1, 0.8, 0.5), p - Vector3(0.1, 0.8, 0.5), 0.0114)
	elif place.ends_with("torn"):
		var aw = aws[1]
		var box := RigidBody3D.new()
		box.mass = 40.0
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		(cs.shape as BoxShape3D).size = Vector3.ONE * 0.35
		box.add_child(cs)
		b.get_parent().add_child(box)
		box.global_position = aw.global_transform * aw.surface(aw.length * 0.36, aw.slope * 0.5) + Vector3.UP * 1.2
		await _ticks(tree, 90)
		box.queue_free()
		await _ticks(tree, 360)
	elif place.ends_with("alight"):
		var aw = aws[2]
		aw.ignite(Vector2(aw.length * 0.35, aw.slope * 0.75))
		await _ticks(tree, int(ALIGHT * 60.0))
	elif place.ends_with("down"):
		b.break_member(b.get_member(aws[1].beam))
		await _ticks(tree, 300)
	for aw in aws:
		print("STAGE %s %s at %s: awake %s, alight %s, down %s, cost %s" % [place, aw.name, aw.global_position, aw.awake, aw.alight(), aw.down, aw.cost])
		aw.cost = {}


func _ticks(tree: SceneTree, n: int) -> void:
	for k in n:
		await tree.physics_frame
