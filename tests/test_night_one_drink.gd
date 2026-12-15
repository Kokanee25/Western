extends TestCase
## A drink on No Law's first night (#1841; BarService.order, FolkDayBook._story_on): the playtest of
## 2026-12-10 (item 4) had "He's busy" to every E and G all evening, the bar held from the murder's
## `earliest` - 1.5 h because the night's script was counted as on before it had begun. Now:
## - the barkeep serves all evening till the murder's begun (19:45, 21:00), the town's own talk still
##   held for the room's script;
## - the murder still starts when you sit with a hand dealt you, and at its 22:00 fallback never sat;
## - while it runs the bar's shut to you.

var holder: Node
var valley: ValleyWorld


func before_each() -> void:
	ValleyFolk.murder_auto = true
	StoryState.clear()
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func after_each() -> void:
	var f := valley.folk if valley != null and is_instance_valid(valley) else null
	if f != null and f.murder != null and is_instance_valid(f.murder):
		f.murder.reset()
	ValleyFolk.murder_auto = true
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _clock() -> DayCycle:
	return valley.get_node(^"DayCycle") as DayCycle


func _at(h: float, settle := 60) -> void:
	_clock().set_time(h)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(settle)


## Stood at the bar before the barkeep, facing him (false if he isn't serving).
func _at_bar() -> bool:
	var p := _player()
	var at := valley.folk.service.customer_spot()
	if at.is_empty():
		return false
	p.global_position = at[0]
	p.velocity = Vector3.ZERO
	var to: Vector3 = (at[1] as Vector3) - (at[0] as Vector3)
	p.rotation.y = atan2(-to.x, -to.z)
	await physics_frames(3)
	return p.drink.bar_here() != null


## A whiskey ordered at the bar, and the pour waited out; the order's answer.
func _whiskey() -> Dictionary:
	var bar := valley.folk.service
	var o := _player().drink.order(&"whiskey")
	if o.ok:
		await wait_until(func() -> bool: return not bar.report().pouring, 60 * 6)
	return o


func test_drinks_all_evening_and_the_murder_comes_when_you_sit() -> void:
	var f := valley.folk
	await _at(19.7)
	f.daybook.set_up_no_law(19.75)
	await physics_frames(60 * 4)
	check(f.daybook._story_on(), "night one: the town's talk is held for the room's script")
	check(not f.daybook._story_on(true), "but not the bar: the murder hasn't begun")
	check(await _at_bar(), "at the bar at 19:45 (%s)" % f.service.report())
	var o := await _whiskey()
	check(o.ok, "a whiskey at 19:45 on night one (%s)" % o)
	# 21:00: the Loudmouth's bit may be on; the barkeep isn't in it, and still serves.
	await _at(21.0, 60 * 3)
	check(f.murder == null, "no murder yet, never sat")
	check(await _at_bar(), "at the bar at 21:00 (%s)" % f.service.report())
	o = await _whiskey()
	check(o.ok, "a whiskey at 21:00 (%s, bit %s)" % [o, StoryState.get_fact("nolaw.bit", "")])
	var r := _player().drink.order(&"round")
	check(r.ok or r.why == "busy", "G, a round, isn't held either (%s)" % r)
	await wait_until(func() -> bool: return not f.service.report().pouring, 60 * 8)
	check(f.murder == null, "drinks don't start it")
	# The bit had its night; sat at the table, a hand played with you: the murder starts.
	if f.bit != null and is_instance_valid(f.bit) and not f.bit.done:
		(f.bit as LoudmouthBit)._cut("the test")
		f.bit.reset()
	StoryState.set_fact("nolaw.bit", "missed", f.town_day(), 21.0)
	var p := _player()
	var ch := f.props.get("chair_s") as KitProp
	p.global_position = Seating.spot(ch) - ch.global_basis.z * 0.5
	p.velocity = Vector3.ZERO
	p.rotation.y = atan2(-ch.global_basis.z.x, -ch.global_basis.z.z)
	await physics_frames(2)
	p.seat.use()
	await physics_frames(10)
	check(p.seat.seated(), "sat at the card table (%s)" % p.seat.report())
	f.cards.speed = 6.0
	var began := await wait_until(func() -> bool: return f.murder != null, 60 * 200)
	check(began, "the murder starts once you've sat and played a hand (%s, %d played)" % [f.cards.state, f._your_hands])
	if f.murder != null:
		check_eq(String(f.murder.opts.get("why", "")), "seated", "started by your seat")
		check(f.daybook._story_on(true), "and now the bar's the scene's")


func test_refused_only_while_the_murder_runs_and_the_fallback_hour() -> void:
	var f := valley.folk
	StoryState.set_fact("nolaw.bit", "missed", f.town_day(), 21.0)
	await _at(21.85)
	f.daybook.set_up_no_law(21.9)
	await physics_frames(60 * 4)
	check(await _at_bar(), "at the bar at 21:54 (%s)" % f.service.report())
	var o := await _whiskey()
	check(o.ok, "a whiskey just before the fallback (%s)" % o)
	check(f.murder == null, "never sat: no murder before 22:00")
	await _at(22.02, 60 * 2)
	var began := await wait_until(func() -> bool: return f.murder != null, 60 * 10)
	check(began, "the murder starts at its 22:00 fallback, never sat")
	if f.murder == null:
		return
	check_eq(String(f.murder.opts.get("why", "")), "hour", "by the hour")
	await physics_frames(30)
	var p := _player()
	await _at_bar()
	o = p.drink.order(&"whiskey")
	check(not o.ok and o.why in ["held", "away"], "while it runs, no drink (%s)" % o)
