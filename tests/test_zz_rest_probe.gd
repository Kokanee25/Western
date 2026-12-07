extends TestCase
## TEMP probe (#1676): many dead men; who never rests, and what moves.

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
	var p := Node3D.new()
	p.add_to_group(&"player")
	world.add_child(p)

func after_each() -> void:
	world.queue_free()
	await physics_frames(2)

func _one(seed_value: int, at: Vector3) -> int:
	var man := HumanBody.new()
	man.rng_seed = seed_value
	man.has_gun = false
	world.add_child(man)
	man.global_position = at
	await physics_frames(3)
	man.physiology._die(&"test")
	man.go_limp()
	for i in 60 * 16:
		await physics_frames(1)
		if man.resting:
			man.queue_free()
			return i
	# never: log each part
	var out := []
	for k: StringName in man.parts:
		var rb := man.parts[k] as RigidBody3D
		out.append("%s v=%.4f w=%.4f y=%.3f sl=%s" % [k, rb.linear_velocity.length(), rb.angular_velocity.length(), rb.global_position.y, rb.sleeping])
	print("NEVER seed=%d at=%s reason=%s\n  %s" % [seed_value, at, man.rest_reason(), "\n  ".join(out)])
	man.queue_free()
	return -1

func test_probe() -> void:
	var n := int(OS.get_environment("PROBE_N")) if OS.get_environment("PROBE_N") != "" else 40
	var never := 0
	var worst := 0
	for s in n:
		var at := Vector3(5.0 + 0.013 * s, 0, 0.007 * s)
		var f: int = await _one(11 + s, at)
		if f < 0:
			never += 1
		else:
			worst = maxi(worst, f)
	print("PROBE n=%d never=%d worst=%d" % [n, never, worst])
	check(true, "")
