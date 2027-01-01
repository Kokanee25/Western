extends RefCounted
## For look_cost.gd's `--stage=` (#2312): the New Occidental's awnings put in a state before a place is drawn or
## measured, by the place's name: "...shot" balls through the first, "...torn" forty kilos through the middle one,
## "...alight" the last burning for ALIGHT seconds, "...down" the middle one's beam broken. Each adds to the last.
## Untyped where it touches game classes (look_cost's reason).

const ALIGHT := 9.0
const SLOW_US := 1000

var _aws: Array = []
var _tick := 0
var _most := {}
var _slow := 0


## Every tick from the first place on: what each awning spent on it, and any over SLOW_US printed beside a fixed
## sum timed on the same tick (slow too, it's the machine that stood still and not the awning).
func _watch() -> void:
	_tick += 1
	var u := Time.get_ticks_usec()
	var s := 0.0
	for k in 2000:
		s += sqrt(k)
	var control := Time.get_ticks_usec() - u
	for aw in _aws:
		if not is_instance_valid(aw):
			continue
		for k in aw.cost:
			_most[k] = maxi(int(_most.get(k, 0)), aw.cost[k])
			if aw.cost[k] > SLOW_US:
				_slow += 1
				if _slow <= 60:
					print("STAGE slow tick %d %s %s: all of it %s; the fixed sum %d us" % [_tick, aw.name, k, aw.cost, control])
		aw.cost = {}


func stage(tree: SceneTree, place: String) -> void:
	var b: Node3D = tree.root.find_child("Building_saloon", true, false)
	var aws: Array = b.get_meta(&"thin_cloths", []) if b else []
	if aws.is_empty():
		push_error("stage_awnings: no awnings on %s" % b)
		return
	if _aws.is_empty():
		_aws = aws
		tree.physics_frame.connect(_watch)
	if place.ends_with("shot"):
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for k in 14:
			var aw = aws[0]
			# From where a man stands shooting at it, down in the street.
			var eye: Vector3 = aw.global_transform * Vector3(-0.6, aw.bar.y - 1.9, aw.bar.z + 3.2)
			var p: Vector3 = aw.global_transform * aw.surface(rng.randf_range(0.15, aw.length - 0.15), aw.slope + rng.randf_range(0.04, 0.2) if k % 2 == 0 else rng.randf_range(0.4, aw.slope))
			aw.take_ball(eye, p + (p - eye).normalized() * 0.6, 0.0114)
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
		if tree.get_first_node_in_group(&"fire_system") == null:  # (the valley has none, FireSystem.in_play: this tool's own)
			var fire: Node = load("res://src/fire/fire_system.gd").new()
			fire.name = "FireSystem"
			b.get_parent().add_child(fire)
			await _ticks(tree, 10)
		aw.ignite(Vector2(aw.length * 0.35, aw.slope * 0.75))
		await _ticks(tree, int(ALIGHT * 60.0))
	elif place.ends_with("down"):
		b.break_member(b.get_member(aws[1].beam))
		await _ticks(tree, 300)
	for aw in aws:
		print("STAGE %s %s at %s: awake %s, alight %s, down %s" % [place, aw.name, aw.global_position, aw.awake, aw.alight(), aw.down])
	print("STAGE %s the most on a tick since the last place: %s; slow ticks so far %d" % [place, _most, _slow])
	_most = {}


func _ticks(tree: SceneTree, n: int) -> void:
	for k in n:
		await tree.physics_frame
