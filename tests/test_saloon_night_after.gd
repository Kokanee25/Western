extends TestCase
## The saloon the night after No Law's murder (#1527, #1528; the whole-slice playtest of 2026-12-03):
## in the same sitting, the next evening's barkeep pours and the card table deals a new hand with a
## free chair (the murder's holds let go by the system, not only by a load); and the front door
## lets you, a bound prisoner and the led drunk out of saloon B at 22:30.

var holder: Node
var valley: ValleyWorld


func before_each() -> void:
	ValleyFolk.murder_auto = true
	StoryState.clear("nolaw.")
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func after_each() -> void:
	ValleyFolk.murder_auto = true
	StoryState.clear("nolaw.")
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _folk() -> ValleyFolk:
	return valley.folk


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _clock() -> DayCycle:
	return valley.get_node(^"DayCycle") as DayCycle


func _at(h: float) -> void:
	_clock().set_time(h)
	await physics_frames(1)
	_folk()._look = 0.0
	await physics_frames(60)


## The clock on to `day` at `h` as time passes (the hours each go by).
func _on_to(day: int, h: float) -> void:
	var c := _clock()
	var hours := float(day) * 24.0 + h - (float(c.day) * 24.0 + c.time_of_day)
	if hours > 0.0:
		c.pass_hours(hours)
		c.apply_visuals()
	await physics_frames(1)
	_folk()._look = 0.0
	await physics_frames(60)


func _sit(c: String) -> void:
	var p := _player()
	var ch := _folk().props["chair_" + c] as KitProp
	p.global_position = Seating.spot(ch) - ch.global_basis.z * 0.5
	p.velocity = Vector3.ZERO
	var to := ch.global_basis.z
	p.rotation.y = atan2(-to.x, -to.z)
	await physics_frames(2)
	p.seat.use()
	await physics_frames(10)


func _at_bar() -> bool:
	var p := _player()
	var at := _folk().service.customer_spot()
	if at.is_empty():
		return false
	p.global_position = at[0]
	p.velocity = Vector3.ZERO
	var to: Vector3 = (at[1] as Vector3) - (at[0] as Vector3)
	p.rotation.y = atan2(-to.x, -to.z)
	await physics_frames(3)
	return p.drink.bar_here() != null


func _why_story(f: ValleyFolk) -> String:
	var acts := []
	for id: StringName in f.state:
		if f.state[id] == &"act":
			acts.append(id)
	return "murder %s, funeral %s, acts %s" % [f.murder.done if f.murder else "-", f.funeral.done if f.funeral else "-", acts]


func test_the_night_after_the_murder_the_bar_pours_and_the_table_deals() -> void:
	ValleyFolk.murder_auto = false
	await _at(21.0)
	var f := _folk()
	var p := _player()
	await _sit("s")
	ValleyFolk.murder_auto = true
	await _at(22.0)
	var m := f.murder as NoLawMurder
	check(m != null, "the murder starts")
	if m == null:
		return
	var over := await wait_until(func() -> bool: return m.done, 60 * 120)
	check(over, "it plays out (%s)" % m.result())
	var earl := f.folk_man(&"earl")
	if earl != null and earl.physiology.alive:
		earl.physiology._die(&"blood_loss")
	if p.seat.seated():
		p.seat.use()
		await physics_frames(10)
	print("  after the murder: %s; cards %s" % [_why_story(f), f.cards.report()])
	# The night through to the morning (Earl to the undertaker's once you're away: the regulars' `if`);
	# day 2's scene at the doctor's played (its own test's: its fact set here), on to the evening.
	p.global_position = f.lot_point("hotel", 4.0, -12.0)
	var day := _clock().day + 1
	await _on_to(day, 6.0)
	check_eq(StoryState.get_fact("nolaw.earl"), "undertaker", "Earl at the undertaker's by morning")
	StoryState.set_fact("nolaw.sheriff", "dead", day, 9.0)
	await _on_to(day, 20.5)
	print("  the next evening: %s; story_on %s; cards %s" % [_why_story(f), f._story_on(), f.cards.report()])
	check(not f._story_on(), "no story's scene on the next evening (%s)" % _why_story(f))
	check(await _at_bar(), "at the bar (%s)" % f.service.report())
	var o := p.drink.order(&"whiskey")
	check(o.ok, "the barkeep pours (%s)" % o)
	# An act across town (day 2's deathbed at the doctor's, unplayed) doesn't hold the bar; one in the room would.
	var was: StringName = f.state.get(&"doctor", &"out")
	f.state[&"doctor"] = &"act"
	check(f._story_on() and not f._story_on(true), "the doctor's act out of the room isn't the bar's")
	f.state[&"doctor"] = was
	var r: Dictionary = f.cards.report()
	check(r.held.is_empty(), "the table not held by the murder (%s)" % r)
	# The evening's men sit down to it and deal a new hand, a chair free for you.
	var dealt := await wait_until(func() -> bool: return f.cards.state not in [&"idle", &"stopped"], 60 * 60)
	var sat: Array = f.cards.sat().map(func(s: Array) -> String: return String((s[1] as Node).get(&"person_id")) if s[1] is HumanBody else "you")
	check(dealt, "a new hand dealt (%s; sat %s)" % [f.cards.report().state, sat])
	var free := f.cards.chairs.filter(func(c: KitProp) -> bool: return c != null and is_instance_valid(c) and not c.loose and c.seated == null)
	check(not free.is_empty(), "a free chair at it (sat %s)" % [sat])
	if not free.is_empty():
		var ch := free[0] as KitProp
		p.global_position = Seating.spot(ch) - ch.global_basis.z * 0.5
		var to := ch.global_basis.z
		p.rotation.y = atan2(-to.x, -to.z)
		await physics_frames(2)
		p.seat.use()
		await physics_frames(10)
		check(p.seat.seated(), "you sit down to it (%s)" % p.seat.report())



## You by the forward key, steered by `way`: true at its end within `max_s`.
func _walk(way: Array[Vector3], max_s: float) -> bool:
	var p := _player()
	for i in int(max_s * 60.0):
		while not way.is_empty() and Vector2(p.global_position.x - way[0].x, p.global_position.z - way[0].z).length() < 0.5:
			way.pop_front()
		if way.is_empty():
			Input.action_release(&"move_forward")
			return true
		var to := way[0] - p.global_position
		p.rotation.y = atan2(-to.x, -to.z)
		Input.action_press(&"move_forward")
		await physics_frames(1)
	Input.action_release(&"move_forward")
	return false


## Out on the porch or the walk: past saloon B's corner doors (the diagonal wall from (10.06, -10.20)
## to (7.75, -12.51), outside its north-west side) or in front of its front wall (z -10.2).
func _outside(at: Vector3) -> bool:
	return at.z > -9.9 or at.z - at.x > -20.26 + 0.4


func test_you_a_prisoner_and_the_drunk_walk_out_of_the_front_door_at_night() -> void:
	ValleyFolk.murder_auto = false
	StoryState.set_fact("nolaw.deputy", true)
	var c := _clock()
	c.day = 3
	await _at(22.5)
	var f := _folk()
	var p := _player()
	# Where the playtest stood (#1528), south-west of the doors inside: the walk out stopped on a leaf.
	var start := Vector3(9.0, 0.0, -13.0)
	start.y = f.floor_under(start.x, start.z, 1.5) + 0.05
	p.global_position = start
	p.velocity = Vector3.ZERO
	await physics_frames(5)
	# The drunk, led (G at him: TownDrunk.take_shout), a pace behind you.
	var drunk := f.folk_man(TownDrunk.ID)
	check(drunk != null, "the drunk in the world (%s)" % f.state.get(TownDrunk.ID))
	if drunk != null:
		drunk.global_position = start + Vector3(0.8, 0.0, -1.2)
		f.drunk.led = true
		f.state[TownDrunk.ID] = &"called"
	# A prisoner: a man given up and bound, told to come (OutlawBrain.arrest).
	var con := HumanBody.new()
	con.name = "Prisoner"
	con.person_id = &"prisoner"
	con.rng_seed = 7
	con.body_model = &"hothead_lyle_s1"
	var b := OutlawBrain.new()
	b.name = "Brain"
	con.add_child(b)
	con.enter(valley, start + Vector3(-0.6, 0.0, -1.4), 0.0)
	await physics_frames(5)
	b.mood = OutlawBrain.Mood.SURRENDERED
	b.target = null
	check(b.arrest(p) and b.follow, "bound and told to come")
	await physics_frames(10)
	# Through the doors onto the walk, then along it east, as you'd go up the street.
	var out: Array[Vector3] = [Vector3(8.9, 0.0, -10.4), Vector3(8.9, 0.0, -8.6), Vector3(12.0, 0.0, -8.6)]
	await _walk(out, 30.0)  # (the drunk a pace behind may stand in your way at the end of it: outside is enough)
	check(_outside(p.global_position) and p.global_position.x > 10.5, "you walk out of the front door and along the walk (at %s)" % p.global_position)
	# Wait on the porch for them.
	var both := await wait_until(func() -> bool:
		return (drunk == null or _outside(drunk.global_position)) and (con == null or _outside(con.global_position)), 60 * 30)
	check(both, "the drunk (%s) and the prisoner (%s) come out after you" % [drunk.global_position if drunk else "-", con.global_position])
	con.queue_free()

