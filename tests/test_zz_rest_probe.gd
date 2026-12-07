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
	var fell_at := -1
	var last := {}
	var reasons := {}
	var secs := []
	var prev := {}
	for i in 60 * 16:
		await physics_frames(1)
		var why := String(man.rest_reason())
		reasons[why] = int(reasons.get(why, 0)) + 1
		if OS.get_environment("TRACE") != "" and i > 200 and (man.parts[&"pelvis"] as RigidBody3D).linear_velocity.length() > 0.08:
			var pv := (man.parts[&"pelvis"] as RigidBody3D)
			var nex := 0
			var ncon := 0
			for k: StringName in man.parts:
				nex += (man.parts[k] as RigidBody3D).get_collision_exceptions().size()
			print("TRACE %d pv=%.3f pw=%.3f py=%.4f why=%s ex=%d sp=%d ap=%d kids=%d" % [i, pv.linear_velocity.length(), pv.angular_velocity.length(), pv.global_position.y, why, nex, man._spared.size(), man._apart.size(), man.get_child_count()])
		if i % 60 == 0:
			var mx := 0.0
			var who := ""
			for k: StringName in man.parts:
				var rb := man.parts[k] as RigidBody3D
				if prev.has(k):
					var d: float = rb.global_position.distance_to(prev[k])
					if d > mx:
						mx = d
						who = k
				prev[k] = rb.global_position
			secs.append("%s%.0f" % [who.left(5), mx * 1000.0])
		if fell_at < 0 and why == "moving":
			fell_at = i
		for k: StringName in man.parts:
			var rb := man.parts[k] as RigidBody3D
			if rb.linear_velocity.length() + rb.angular_velocity.length() * 0.15 > 0.03:
				last[k] = i
		if man.resting:
			if i > 500:
				var ks := last.keys()
				ks.sort_custom(func(a, b): return last[a] > last[b])
				var top := []
				for k in ks.slice(0, 5):
					top.append("%s@%d" % [k, last[k]])
				print("SLOW seed=%d rest=%d mm/s: %s" % [seed_value, i, " ".join(secs)])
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
	var total := 0.0
	var s0 := int(OS.get_environment("S0")) if OS.get_environment("S0") != "" else 0
	for s in range(s0, s0 + n):
		var at := Vector3(5.0 + 0.013 * s, 0, 0.007 * s)
		var f: int = await _one(11 + s, at)
		if f < 0:
			never += 1
		else:
			worst = maxi(worst, f)
			total += f
	print("PROBE n=%d never=%d worst=%d mean=%.1f" % [n, never, worst, total / maxf(1.0, n - never)])
	check(true, "")


## Replay CI's state (STATE_FILE: the STATE line's dictionary) on a fresh ragdoll.
func test_replay() -> void:
	var path := OS.get_environment("STATE_FILE")
	if path == "":
		return
	var st: Dictionary = str_to_var(FileAccess.get_file_as_string(path))
	var man := HumanBody.new()
	man.name = "Dead"
	man.rng_seed = 11
	man.has_gun = false
	world.add_child(man)
	man.global_position = Vector3(5, 0, 0)
	await physics_frames(3)
	man.physiology._die(&"test")
	man.go_limp()
	await physics_frames(int(OS.get_environment("PRE")) if OS.get_environment("PRE") != "" else 480)
	for k: String in st:
		var rb := man.parts[StringName(k)] as RigidBody3D
		var a: Array = st[k]
		PhysicsServer3D.body_set_state(rb.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, a[0])
		PhysicsServer3D.body_set_state(rb.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, a[1])
		PhysicsServer3D.body_set_state(rb.get_rid(), PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, a[2])
	man.end_rest()
	for k: StringName in man.parts:
		var rb := man.parts[k] as RigidBody3D
		rb.sleeping = false
		if OS.get_environment("DAMP") != "" and rb.angular_damp == 2.0:
			rb.angular_damp = float(OS.get_environment("DAMP"))
		rb.contact_monitor = true
		rb.max_contacts_reported = 8
	print("REPLAY reason at load: %s" % man.rest_reason())
	var limit := int(OS.get_environment("FRAMES")) if OS.get_environment("FRAMES") != "" else 1440
	for i in limit:
		await physics_frames(1)
		if i % 120 == 0:
			var out := []
			for k: StringName in man.parts:
				var rb := man.parts[k] as RigidBody3D
				out.append("%s v=%.4f w=%.4f p=(%.3f,%.3f,%.3f)" % [k, rb.linear_velocity.length(), rb.angular_velocity.length(), rb.global_position.x, rb.global_position.y, rb.global_position.z])
			print("REPLAY f=%d %s\n  %s" % [i, man.rest_reason(), "\n  ".join(out)])
			if i == 120 or i == 600:
				for k: StringName in man.parts:
					var rb := man.parts[k] as RigidBody3D
					var ds := PhysicsServer3D.body_get_direct_state(rb.get_rid())
					var cs := []
					for c in ds.get_contact_count():
						var o := ds.get_contact_collider_object(c) as Node
						cs.append("%s n=(%.2f,%.2f,%.2f) i=%.3f" % [o.name if o else "?", ds.get_contact_local_normal(c).x, ds.get_contact_local_normal(c).y, ds.get_contact_local_normal(c).z, ds.get_contact_impulse(c).length()])
					print("CONTACT %s: %s" % [k, ", ".join(cs)])
		if man.resting:
			print("REPLAY rested at %d" % i)
			return
	print("REPLAY never rested in %d" % limit)
