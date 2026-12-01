extends TestCase
## #1091's must (#1250): in the line shack, the front door kicked in, Joe walks from the door down the
## west lane, through the back storeroom's door (shut by Kett; Joe lifts its latch) to Kett, ten runs
## with the door's pieces wherever they land (each run kicked from a different spot along the door,
## the shack's own dice seeded anew). He gets there on his own feet every time: never stuck on the
## sill or the pieces (the cabin's step-over fallbacks, "Joe over the ...", never fire).

var holder: Node
var valley: Node
## (#1284: PR #1402's CI-only red, Joe freed in run 2) What went on round him: who left and why, hours
## passed, your deeds, each with the stack that sent it. Printed when he goes.
var _seen: Array[String] = []


func _ready() -> void:
	Events.hours_passed.connect(_on_hours)
	Events.person_left.connect(_on_left)
	Events.deed.connect(_on_deed)
	Events.body_hit.connect(_on_hit)


func after_all() -> void:
	Events.hours_passed.disconnect(_on_hours)
	Events.person_left.disconnect(_on_left)
	Events.deed.disconnect(_on_deed)
	Events.body_hit.disconnect(_on_hit)


func _log(what: String) -> void:
	var st := get_stack().slice(1, 14).map(func(f: Dictionary) -> String: return "%s:%d %s" % [String(f.source).get_file(), f.line, f.function])
	_seen.append("f%d %s <- %s" % [Engine.get_physics_frames(), what, " < ".join(st)])
	if _seen.size() > 30:
		_seen.pop_front()


## On Joe: says the stack when he leaves the tree or is deleted (a direct free() shows its caller; a
## queue_free shows the frame's flush, so `_watch_joe` notes the frame he was queued in).
class JoeWatch extends Node:
	var say: Callable

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE and say.is_valid():
			say.call("PREDELETE of Joe's watch (Joe queued %s)" % (get_parent() != null and get_parent().is_queued_for_deletion()))


func _watch_joe(m: NoJusticeCabin) -> void:
	var w := JoeWatch.new()
	w.name = "JoeWatch1284"
	w.say = _log_now
	m.joe.add_child(w)
	m.joe.tree_exiting.connect(func() -> void:
		_log_now("Joe tree_exiting (queued %s, parent %s)" % [m.joe.is_queued_for_deletion(), m.joe.get_parent().get_path() if m.joe.get_parent() else "none"]))
	var path := []
	var queued := [false]
	var tick := func() -> void:
		if not is_instance_valid(m) or not is_instance_valid(m.joe):
			return
		var pp := String(m.joe.get_parent().get_path()) if m.joe.get_parent() else "none"
		if path.is_empty() or path[0] != pp:
			_log_now("Joe's parent now %s" % pp)
			path.clear()
			path.append(pp)
		var up := []
		var n: Node = m.joe.get_parent()
		while n != null:
			if n.is_queued_for_deletion():
				up.append(String(n.name))
			n = n.get_parent()
		if (m.joe.is_queued_for_deletion() or not up.is_empty()) and not queued[0]:
			queued[0] = true
			_log_now("Joe queued for deletion (cabin %s t %.2f; ancestors queued %s; Joe at %s, alive %s)" % [
					m.state, m.t, up, m.joe.global_position, m.joe.physiology.alive])
	get_tree().physics_frame.connect(tick)
	m.tree_exiting.connect(func() -> void: get_tree().physics_frame.disconnect(tick), CONNECT_ONE_SHOT)


## Printed there and then (and kept), with its stack.
func _log_now(what: String) -> void:
	_log(what)
	print("  #1284 %s" % _seen[-1])


func _on_hours(hours: float, why: StringName) -> void:
	_log("hours_passed %.1f %s" % [hours, why])


func _on_left(who: Node, why: StringName) -> void:
	_log("person_left %s %s" % [who.name if is_instance_valid(who) else "?", why])


## What hurt you, and the loose pieces by it (#1284: on CI you were out cold in run 2, and came round).
func _on_hit(info: Dictionary) -> void:
	if StringName(info.get("person_id", &"")) != &"player":
		return
	var at: Vector3 = info.get("position", Vector3.ZERO)
	var p := _player()
	var near := []
	for n in get_tree().get_nodes_in_group(&"rubble"):
		var rb := n as RigidBody3D
		if rb != null and rb.global_position.distance_to(at) < 2.0:
			near.append("%s %.1f kg v %s at %s" % [rb.get_meta(&"members", rb.name), rb.mass, rb.linear_velocity.snappedf(0.1), rb.global_position.snappedf(0.01)])
	_log_now("you hit: %s %s %s J %s at %s (you at %s, conscious %s); pieces by it: %s" % [info.get("kind"), info.get("segment"),
			info.get("joules"), info.get("harm"), at.snappedf(0.01), p.global_position.snappedf(0.01) if p else Vector3.ZERO,
			p.wounds.physiology.is_conscious() if p and p.wounds else null, near])


func _on_deed(actor: Node, kind: StringName, target: Node, _at: Vector3) -> void:
	_log("deed %s %s -> %s" % [actor.name if is_instance_valid(actor) else "?", kind, target.name if is_instance_valid(target) else "?"])


func after_each() -> void:
	StoryState.clear()
	var p := _player()
	if p:
		p.input_enabled = true
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _put(at: Vector3, look_at := Vector3.INF) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	if look_at != Vector3.INF:
		var to := look_at - at
		p.rotation.y = atan2(-to.x, -to.z)


func _start() -> NoJusticeCabin:
	# The last run's valley out first (#1402's CI: they were all kept, ten valleys stacked in one physics
	# space, and `_player()` found run 0's player; on CI's slower machine Joe or Kett was freed mid-run 2).
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	return Moment.start_named(&"no_justice_cabin", valley, null, {"set_up": true, "pace": 0.25}) as NoJusticeCabin


func _kick_in(m: NoJusticeCabin, side: float) -> void:
	var p := _player()
	var along := m.shack.global_basis.x * side
	var door := m.hideout._shack_door(0.0) + along
	for i in 6:
		if m.door_open():
			break
		_put(m.hideout._shack_door(0.75) + along, door + Vector3.UP * 0.8)
		p.add_look(Vector2(0.0, -8.0 - p.get_pitch_degrees()))
		await physics_frames(2)
		var was := m.kicks
		p.shove.wants = &"kick"
		await wait_until(func() -> bool: return m.kicks > was or p.shove.move == &"", 90)
		await wait_until(func() -> bool: return p.shove.move == &"", 120)
		await physics_frames(20)


func test_joe_walks_from_the_door_to_kett_ten_times() -> void:
	var reached := 0
	var sides := [0.0, 0.3, -0.3, 0.15, -0.15, 0.4, -0.4, 0.05, -0.25, 0.25]
	for run in 10:
		_seen.clear()
		var m := await _start()
		check(m != null and not m.done, "run %d starts" % run)
		if m == null:
			return
		(m.shack.get(&"_rng") as RandomNumberGenerator).seed = 7000 + run * 31
		_watch_joe(m)
		check(m.hideout.in_storeroom(m.kett.global_position), "run %d: Kett hides in the storeroom" % run)
		check(m.store_shut(), "run %d: he's pulled its door to" % run)
		await _kick_in(m, sides[run])
		check(m.door_open(), "run %d: the door's in (%s)" % [run, m.result()])
		await physics_frames(60)  # (the pieces down)
		# In (he gives up), then aside by the east wall, out of the lane.
		_put(m._local([2.1, 1.3]), m.kett.global_position)
		await physics_frames(10)
		_put(m._local([3.0, 1.0]), m.kett.global_position)
		var got := await wait_until(func() -> bool: return m.state == &"ask" or m.done or not is_instance_valid(m.joe) \
				or not is_instance_valid(m.kett), 60 * 45)
		if not is_instance_valid(m.joe) or not is_instance_valid(m.kett):
			# (#1402's CI, run 2 twice, never here: say which went and what the cabin was doing)
			check(false, "run %d: %s freed in state %s (%s)" % [run, "Joe" if not is_instance_valid(m.joe) else "Kett",
					m.state, m.timeline.slice(-14)])
			var pw := _player().wounds if _player() else null
			print("  #1284 diag: player conscious %s, out_cold %.2f\n    %s" % [
					pw.physiology.is_conscious() if pw else null, pw.out_cold if pw else -1.0, "\n    ".join(_seen)])
			return
		var d := NoJusticeCabin._flat(m.joe.global_position, m.kett.global_position)
		var hops := m.timeline.filter(func(e: Array) -> bool: return String(e[1]).begins_with("Joe over the"))
		# (he asks from his place 0.8 m short of Kett, within 0.5 of it: NoJusticeCabin's knife step; in the
		# storeroom's doorway) Then the shake: he goes on to Kett with the knife (in reach: 0.95 m).
		var asked_d := d
		if got and m.state == &"ask":
			var p := _player()
			for k: float in [0.5, 1.0, 0.5, 0.0, -0.5, -1.0, -0.5, 0.0, 0.5, 1.0, 0.5, 0.0]:
				p.add_look(Vector2(12.0 * k, 0.0))
				await physics_frames(3)
			got = await wait_until(func() -> bool: return m.stabs > 0 or m.done, 60 * 30)
			d = NoJusticeCabin._flat(m.joe.global_position, m.kett.global_position)
			hops = m.timeline.filter(func(e: Array) -> bool: return String(e[1]).begins_with("Joe over the"))
		var ok := got and m.stabs > 0 and d < 0.95 and hops.is_empty() and not m.store_shut()
		print("  run %d (kicked at %+.2f): %s, asked %.2f m from Kett, at the knife %.2f m (in the storeroom %s), its door shut %s, step-overs %d" % [
				run, sides[run], m.state, asked_d, d, m.hideout.in_storeroom(m.joe.global_position), m.store_shut(), hops.size()])
		for e: String in _seen:
			if not e.contains(" deed "):
				print("    #1284: %s" % e)
		check(ok, "run %d: Joe walked to Kett (%s; %.2f m; %s)" % [run, m.state, d, hops])
		if ok:
			reached += 1
		await after_each()
	print("  Joe reached Kett %d of 10" % reached)
	check(reached == 10, "every run (%d of 10)" % reached)
