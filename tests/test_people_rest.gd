extends TestCase
## Bodies at rest stop ticking (sixty-people step 4, #1486): a man lying limp and still ticks only
## every `rest_every`th tick (PeopleTick), with the time he missed, and his bones stop following the
## sleeping ragdoll; shot, dragged, carried, the floor under him gone, a blast near, he ticks the very
## next tick and moves as before; a bleeding man at rest bleeds as he would ticking every tick.

var world: Node3D
var ticks: Array[String] = []


## A node of a man's with a tick of its own, as his brain, face and senses have: it notes each tick.
class Recorder:
	extends Node
	var out: Array[String]
	var deltas: Array[float] = []

	func _enter_tree() -> void:
		(get_parent() as HumanBody).add_ticker(self)

	func _exit_tree() -> void:
		(get_parent() as HumanBody).remove_ticker(self)

	func _ready() -> void:
		set_physics_process(true)

	func tick(delta: float) -> void:
		out.append(get_parent().name)
		deltas.append(delta)


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(300, 1, 300)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	ticks.clear()
	# The player, for the bands (only where he stands: no camera).
	var p := Node3D.new()
	p.name = "PlayerStandIn"
	p.add_to_group(&"player")
	world.add_child(p)


func after_each() -> void:
	PeopleTick.rest_on = true
	Settings.people_bands = Settings.PEOPLE_BANDS
	world.queue_free()
	await physics_frames(2)


func _man(n: String, at: Vector3, seed_value: int) -> HumanBody:
	var man := HumanBody.new()
	man.name = n
	man.rng_seed = seed_value
	man.has_gun = false
	world.add_child(man)
	man.global_position = at
	return man


func _recorder(man: HumanBody) -> Recorder:
	var r := Recorder.new()
	r.name = "Recorder"
	r.out = ticks
	man.add_child(r)
	return r


## A man 5 m from the player, dead and down: back once he rests (false if he never did in 8 s).
func _dead_at_rest(n := "Dead", at := Vector3(5, 0, 0), seed_value := 11) -> HumanBody:
	var man := _man(n, at, seed_value)
	await physics_frames(3)
	man.physiology._die(&"test")
	man.go_limp()
	_sig(man)
	for i in 60 * 8:
		await physics_frames(1)
		if man.resting:
			print("DIAG rested at %d" % i)
			break
	return man


## Two ticks on and still at rest; or, if a piece of him woke as he settled (Jolt's sleep, now and then
## in CI: #1550, and #1553's red once, never locally in 30 runs and a replay of its shard), at rest again
## within 8 s. What's tested is what touches him after. What kept him from rest is noted for `_why`.
func _settled(man: HumanBody) -> void:
	_woke.clear()
	await physics_frames(2)
	if not man.resting:
		var fr := [0]
		await wait_until(func() -> bool:
			_note_woke(man)
			fr[0] += 1
			if fr[0] == 60:
				_intervene(man)
			if fr[0] % 60 == 1 or (fr[0] >= 470 and not man.resting):
				_diag(man, fr[0])
			return man.resting, 480)
		await physics_frames(2)


## TEMP (#1676): each piece's motion while he won't rest.
func _diag(man: HumanBody, f: int) -> void:
	var out := []
	for k: StringName in man.parts:
		var rb := man.parts[k] as RigidBody3D
		if rb == null:
			continue
		out.append("%s v=%.5f w=%.5f p=(%.4f,%.4f,%.4f) sl=%d m=%.2f I=%s" % [k, rb.linear_velocity.length(),
				rb.angular_velocity.length(), rb.global_position.x, rb.global_position.y, rb.global_position.z,
				int(rb.sleeping), rb.mass, rb.inertia])
	print("DIAG f=%d %s %s\n  %s" % [f, man.name, man.rest_reason(), "\n  ".join(out)])
	if f == 1:
		var st := {}
		for k: StringName in man.parts:
			var rb := man.parts[k] as RigidBody3D
			st[String(k)] = [rb.global_transform, rb.linear_velocity, rb.angular_velocity]
		print("STATE " + var_to_str(st).replace("\n", " "))


## Each reason (and, for "moving", each piece awake) that kept him from rest while `_settled` waited.
var _woke := {}


func _note_woke(man: HumanBody) -> void:
	var why := String(man.rest_reason())
	if why == "moving":
		for k: StringName in man.parts:
			var rb := man.parts[k] as RigidBody3D
			if rb != null and not rb.sleeping:
				_woke[String(k)] = int(_woke.get(String(k), 0)) + 1
	elif why != "":
		_woke[why] = int(_woke.get(why, 0)) + 1


## The check's message: why he isn't at rest now, his still ticks, and what woke him as he settled.
func _why(man: HumanBody) -> String:
	return "%s, still %d, woke: %s" % [man.rest_reason(), man.rest_still, _woke]


func _ticks_in(r: Recorder, frames: int) -> int:
	var was := r.deltas.size()
	await physics_frames(frames)
	return r.deltas.size() - was


func test_a_dead_man_lying_still_stops_ticking() -> void:
	var man: HumanBody = await _dead_at_rest()
	var r := _recorder(man)
	# Dead and still he comes to rest: by `_dead_at_rest`'s 8 s, or (a piece woken by Jolt's sleep as he
	# settled, CI-only: #1553's case, red here on PR #1620's shard 4, its replay green) by `_settled`'s 8 more.
	await _settled(man)
	check(man.resting, "dead and still, he came to rest (%s)" % _why(man))
	var tn: PeopleTickTuning = load("res://config/people_tick.tres")
	var n: int = await _ticks_in(r, tn.rest_every * 4)
	check(n >= 3 and n <= 5, "at rest he ticks every %dth tick (%d in %d)" % [tn.rest_every, n, tn.rest_every * 4])
	check(not man.is_processing(), "his bones don't follow the sleeping ragdoll each frame")
	var step := 1.0 / Engine.physics_ticks_per_second
	check_near(r.deltas[-1], tn.rest_every * step, 1e-4, "each tick carries the time he missed")
	# The switch off (the A/B): every tick again, as before.
	PeopleTick.rest_on = false
	await physics_frames(1)
	n = await _ticks_in(r, 20)
	check_eq(n, 20, "rest off: every tick")
	check(man.is_processing(), "and his bones follow the ragdoll again")


func test_shot_at_rest_he_ticks_the_next_tick_and_moves() -> void:
	var man: HumanBody = await _dead_at_rest()
	var r := _recorder(man)
	await _settled(man)
	check(man.resting, "at rest before he's touched (%s)" % _why(man))
	var chest := man.parts[&"chest"] as RigidBody3D
	var was := chest.global_position
	var t: RevolverTuning = load("res://config/revolver.tres")
	var joules := 0.5 * t.bullet_mass * t.muzzle_velocity * t.muzzle_velocity
	var dir := Vector3(-1, -0.3, 0).normalized()
	man.take_bullet(chest, chest.global_position - dir * 0.15, dir, joules, t.bullet_diameter * 0.5, t.bullet_mass, 5.0)
	check(not man.resting, "shot: no longer at rest")
	check(man.is_processing(), "his bones follow the ragdoll from this frame")
	var n: int = await _ticks_in(r, 1)
	check_eq(n, 1, "he ticked the next tick")
	n = await _ticks_in(r, 10)
	check_eq(n, 10, "and every tick while he moves")
	check(chest.global_position.distance_to(was) > 0.002, "the ball moved him (%.4f m)" % chest.global_position.distance_to(was))


func test_dragged_or_carried_at_rest_he_ticks_the_next_tick() -> void:
	var man: HumanBody = await _dead_at_rest()
	var r := _recorder(man)
	await _settled(man)
	check(man.resting, "at rest before he's touched (%s)" % _why(man))
	man.dragged_by = world.get_node("PlayerStandIn")
	var n: int = await _ticks_in(r, 1)
	check_eq(n, 1, "a hand on him (dragged): he ticked the next tick")
	check(not man.resting, "and isn't at rest")
	n = await _ticks_in(r, 40)
	check_eq(n, 40, "every tick while he's held")
	man.dragged_by = null
	var other: HumanBody = await _dead_at_rest("Other", Vector3(-5, 0, 0), 12)
	var r2 := _recorder(other)
	await physics_frames(2)
	other.carried = true
	n = await _ticks_in(r2, 1)
	check_eq(n, 1, "carried: he ticked the next tick")


func test_a_piece_of_him_woken_in_the_physics_wakes_him() -> void:
	var man: HumanBody = await _dead_at_rest()
	var r := _recorder(man)
	await _settled(man)
	check(man.resting, "at rest before he's touched (%s)" % _why(man))
	# Something knocks his foot (a rolling barrel, a boot): the engine wakes it, and so he ticks.
	(man.parts[&"foot_l"] as RigidBody3D).apply_central_impulse(Vector3(0, 2, 0))
	await physics_frames(1)
	var n: int = await _ticks_in(r, 1)
	check_eq(n, 1, "a piece woken in the physics: he ticked the next tick")
	check(not man.resting, "not at rest")


func test_the_floor_gone_from_under_him_he_ticks_and_falls() -> void:
	# A floor 2 m up, 4 m square, a dead man on it.
	var floor_body := StaticBody3D.new()
	floor_body.name = "Floor"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 0.1, 4)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(5, 1.95, 0)
	world.add_child(floor_body)
	await physics_frames(2)
	var man: HumanBody = await _dead_at_rest("Upstairs", Vector3(5, 2.0, 0), 13)
	await _settled(man)
	check(man.resting, "at rest on the floor (%s)" % _why(man))
	var r := _recorder(man)
	await _settled(man)
	check(man.resting, "at rest before he's touched (%s)" % _why(man))
	var y := (man.parts[&"pelvis"] as Node3D).global_position.y
	check(y > 1.9, "he lies on the floor (%.2f m)" % y)
	# The floor gives way (as a structure's member breaking says so: RubbleSleep.disturbed).
	floor_body.queue_free()
	RubbleSleep.disturbed(world, Vector3(5, 2.0, 0), 2.5)
	var n: int = await _ticks_in(r, 1)
	check_eq(n, 1, "the floor gone: he ticked the next tick")
	await physics_frames(60)
	var fell := y - (man.parts[&"pelvis"] as Node3D).global_position.y
	check(fell > 1.0, "and fell to the ground (%.2f m)" % fell)


func test_a_blast_near_wakes_him() -> void:
	var man: HumanBody = await _dead_at_rest()
	var r := _recorder(man)
	await _settled(man)
	check(man.resting, "at rest before he's touched (%s)" % _why(man))
	var chest := man.parts[&"chest"] as Node3D
	var was := chest.global_position
	man.take_blast(was + Vector3(1.5, 0.2, 0), 0.2)
	var n: int = await _ticks_in(r, 1)
	check_eq(n, 1, "a blast near: he ticked the next tick")
	await physics_frames(10)
	check(chest.global_position.distance_to(was) > 0.01, "and it moved him (%.3f m)" % chest.global_position.distance_to(was))


## A man down and bleeding (a thigh's artery) near the player, with rest on and off: he bleeds the same.
func _bleed_down(rest: bool) -> Array:
	PeopleTick.rest_on = rest
	var man := _man("Bleeder%s" % rest, Vector3(5, 0, 0), 21)
	await physics_frames(3)
	man.physiology._add_bleed(&"test", &"thigh_r", 6.0, &"spurt")
	man.go_limp()
	var start := man.physiology.blood_ml
	await physics_frames(60 * 10)
	var out := [start - man.physiology.blood_ml, man.physiology.alive, man.resting, man.physiology.total_bleed_rate()]
	man.queue_free()
	await physics_frames(2)
	return out


func test_a_bleeding_man_at_rest_bleeds_at_the_right_rate() -> void:
	var on: Array = await _bleed_down(true)
	var off: Array = await _bleed_down(false)
	check(on[2], "with rest on he came to rest while he bled")
	var lost := float(off[0])
	check(lost > 50.0, "he lost blood (%.0f ml)" % lost)
	check(absf(float(on[0]) - lost) <= maxf(3.0, 0.02 * lost),
			"the same blood lost (%.1f ml against %.1f)" % [on[0], lost])
	check_eq(on[1], off[1], "alive or dead the same")


## TEMP (#1676): his ragdoll's make-up just after go_limp.
func _sig(man: HumanBody) -> void:
	var lines := []
	for c in man.get_children():
		if c is HingeJoint3D:
			var h := c as HingeJoint3D
			lines.append("%s H lo=%.6f hi=%.6f o=%s b=%s" % [h.name, h.get_param(HingeJoint3D.PARAM_LIMIT_LOWER), h.get_param(HingeJoint3D.PARAM_LIMIT_UPPER), h.global_position, h.global_basis.get_euler()])
		elif c is ConeTwistJoint3D:
			var j := c as ConeTwistJoint3D
			lines.append("%s C sw=%.6f tw=%.6f o=%s b=%s" % [j.name, j.get_param(ConeTwistJoint3D.PARAM_SWING_SPAN), j.get_param(ConeTwistJoint3D.PARAM_TWIST_SPAN), j.global_position, j.global_basis.get_euler()])
		elif c is RigidBody3D:
			var rb := c as RigidBody3D
			var ex := []
			for e in rb.get_collision_exceptions():
				ex.append(String((e as Node).name).trim_prefix("Rag_"))
			lines.append("%s R m=%.4f I=%s ld=%.2f ad=%.2f ccd=%s sh=%d ex=%s p=%s" % [rb.name, rb.mass, rb.inertia, rb.linear_damp, rb.angular_damp, rb.continuous_cd, rb.get_child_count(), ex, rb.global_position])
		else:
			lines.append("%s %s" % [c.name, c.get_class()])
	print("SIG %s %d\n  %s" % [man.name, man.get_child_count(), "\n  ".join(lines)])


## TEMP (#1676): INTERVENE=selfoff|damp|sleep on the man who won't rest, 60 frames into the wait.
func _intervene(man: HumanBody) -> void:
	var how := OS.get_environment("INTERVENE")
	print("INTERVENE %s on %s" % [how, man.name])
	var rbs := []
	for k: StringName in man.parts:
		rbs.append(man.parts[k])
	for a: RigidBody3D in rbs:
		if how == "selfoff":
			for b: RigidBody3D in rbs:
				if a != b:
					a.add_collision_exception_with(b)
		elif how == "damp" and a.angular_damp == 2.0:
			a.angular_damp = 0.5
		elif how == "sleep":
			a.sleeping = true
