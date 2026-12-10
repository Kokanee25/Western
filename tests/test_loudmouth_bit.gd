extends TestCase
## The Loudmouth's bit on No Law's first night (#810 step 2, LoudmouthBit; config/moments/loudmouth_bit.json):
## - it starts at its hour (not before) once you're in saloon B's bar room: he walks up to the piano
##   corner, says the town script's lines in order, and the room answers each joke;
## - every laugh at it is a man who can see him (and its sound is at that man's mouth); the sheriff's
##   friends don't laugh at the sheriff joke;
## - trouble in the room (a gun out) cuts it: his sulk line, nolaw.bit = cut, the room's floor handed back;
## - No Law's murder waits for you to sit at the table, a hand played with you and the next dealt, the bit over.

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


func _in(a: float, b: float) -> Vector3:
	var f := valley.folk
	var p := f.hall_point("saloon", [a, 0.95, b])
	p.y = f.floor_under(p.x, p.z, p.y)
	return p


## You in the bar room by the bar's middle (No Law's `you_at`), looking at the card table.
func _put_in() -> void:
	valley.folk.daybook.set_up_no_law(_clock().time_of_day)
	await physics_frames(30)


func _at(h: float, settle := 60) -> void:
	_clock().set_time(h)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(settle)


## Night 1 at `h`, you in the room, the bit begun and walked to his corner (null if it never got there).
func _bit_at(h: float) -> LoudmouthBit:
	await _at(h - 0.05)
	await _put_in()
	await physics_frames(60 * 4)
	await _at(h)
	var f := valley.folk
	await wait_until(func() -> bool: return f.bit != null, 60 * 3)
	var b := f.bit as LoudmouthBit
	if b == null:
		return null
	await wait_until(func() -> bool: return b.done or b.state == &"bit", 60 * 50)
	return b


func test_the_bit_starts_at_its_hour_and_the_room_laughs_where_it_can_see_him() -> void:
	var f := valley.folk
	await _at(20.3)
	await _put_in()
	await physics_frames(60 * 4)
	check(f.room.you_in, "you're in the bar room (%s)" % f.room.report())
	check(f.bit == null and not StoryState.has_fact("nolaw.bit"), "not before its hour (%s)" % StoryState.get_fact("nolaw.bit", ""))
	await _at(20.5)
	await wait_until(func() -> bool: return f.bit != null, 60 * 3)
	var b := f.bit as LoudmouthBit
	check(b != null and String(StoryState.get_fact("nolaw.bit", "")) == "on", "at 20:30 he gets up (%s)" % StoryState.get_fact("nolaw.bit", ""))
	if b == null:
		return
	var walked := await wait_until(func() -> bool: return b.done or b.state == &"bit", 60 * 50)
	check(walked and b.state == &"bit", "he walks to the piano corner (%s)" % b.result())
	var man := f.folk_man(&"loudmouth")
	check(man != null and man.global_position.distance_to(b.spot()) < 1.2, "and stands there")
	check(f.room.held_by == &"bit", "the room's floor is his")
	var over := await wait_until(func() -> bool: return b.done, 60 * 150)
	var r := b.result()
	print("  the bit: %s, %d said, %d answers, %d laughs; %s" % [r.state, r.said.size(), r.answers, r.laughs, r.timeline])
	check(over and b.state == &"done", "it plays to the end (%s)" % r)
	check_eq(b.said.map(func(s: Array) -> String: return s[1]),
			["bit.open", "bit.mules", "bit.sheriff", "bit.doc", "bit.again", "bit.close"], "the script's lines in order")
	check(String(StoryState.get_fact("nolaw.bit", "")) == "done" and f.room.held_by == &"", "done, the floor handed back")
	check(int(r.laughs) >= 2, "the room laughs (%d)" % r.laughs)
	# Every laugh at a joke is a man who sees him: in the room's log with his sound at his mouth.
	var laughs := f.room.log.filter(func(e: Dictionary) -> bool: return e.has("joke") and e.what == &"laugh")
	check(not laughs.is_empty(), "the laughs went through the director's log")
	for e: Dictionary in laughs:
		var by := StringName(String(e.by))
		check(f.room.sees_man(by, man), "%s, laughing at %s, can see him" % [by, e.joke])
	var heard := f.room.sounds.filter(func(s: Dictionary) -> bool: return String(s.sound).begins_with("laugh_"))
	check(heard.all(func(s: Dictionary) -> bool: return f.folk_man(StringName(String(s.by))) != null), "every laugh heard is a man's")
	# The sheriff's friends don't laugh at that one.
	for a: Dictionary in b.answers:
		if a.joke == "bit.sheriff" and a.by in ["miner", "rancher"]:
			check(a.what == "sour", "%s doesn't laugh at the sheriff joke (%s)" % [a.by, a.what])
	# He goes back to the bar.
	var back := await wait_until(func() -> bool: return man.global_position.distance_to(b.spot()) > 2.0, 60 * 30)
	check(back, "back to the bar after")
	b.reset()


func test_only_men_who_see_him_answer() -> void:
	var b := await _bit_at(20.6)
	check(b != null and b.state == &"bit", "the bit's on (%s)" % (b.result() if b else {}))
	if b == null:
		return
	var f := valley.folk
	var man := f.folk_man(&"loudmouth")
	# Every man the room answers with: one who sees him; and a man round a wall isn't asked.
	var got := f.room.answer_joke(&"loudmouth", "test", &"joke", 1.0, {"max": 1.0}, [], 13.0)
	for a: Dictionary in got:
		check(f.room.sees_man(StringName(String(a.by)), man), "%s answers and sees him" % a.by)
	var blind := f.room.ins.filter(func(id: StringName) -> bool: return id != &"loudmouth" and not f.room.sees_man(id, man))
	for a: Dictionary in got:
		check(not blind.has(StringName(String(a.by))), "%s can't see him and didn't answer" % a.by)
	print("  answered %d; out of sight %s" % [got.size(), blind])
	b.reset()


func test_trouble_cuts_it_and_he_sulks_off() -> void:
	var b := await _bit_at(20.6)
	check(b != null and b.state == &"bit", "the bit's on (%s)" % (b.result() if b else {}))
	if b == null:
		return
	var f := valley.folk
	await wait_until(func() -> bool: return b.said.size() >= 2 or b.done, 60 * 30)
	Events.deed.emit(_player(), &"draw", null, _player().global_position)
	var cut := await wait_until(func() -> bool: return b.done, 60 * 3)
	check(cut and b.state == &"cut", "a gun out cuts it (%s)" % b.result())
	check(String(StoryState.get_fact("nolaw.bit", "")) == "cut", "nolaw.bit = cut")
	# A gun out has him afraid: no sulk muttered over his "Don't shoot!" (the playtest heard both at once).
	var brain := f.folk_man(&"loudmouth").get_node(^"Brain") as CivilianBrain
	check(not b.said.any(func(s: Array) -> bool: return s[1] == "bit.cut") or brain.fear < 0.1, "no sulk line while he's afraid (%s, fear %.2f)" % [b.said, brain.fear])
	check(f.room.held_by == &"", "the room's floor handed back")
	Events.deed.emit(_player(), &"holster", null, _player().global_position)
	b.reset()


func test_the_murder_waits_for_your_seat() -> void:
	var f := valley.folk
	await _at(20.4)
	await _put_in()
	# The bit on: the murder waits for it, even sat at the table.
	await _at(20.5)
	await wait_until(func() -> bool: return f.bit != null, 60 * 3)
	check(f.bit != null and f.daybook.bit_on(), "the bit's on")
	f.daybook._maybe_murder(20.6)
	check(f.murder == null, "no murder while he's at it")
	if f.bit != null:
		(f.bit as LoudmouthBit)._cut("the test")
		f.bit.reset()
	check(f.daybook.bit_over(), "the bit's had its night (%s)" % StoryState.get_fact("nolaw.bit", ""))
	# In the room, not sat: no murder.
	await _at(20.8, 60 * 3)
	check(f.murder == null, "not while you stand at the bar (%s)" % f.report().get("_day", {}))
	# Sat at the table (the south chair), the hand dealt you: it starts.
	var p := _player()
	var ch := f.props.get("chair_s") as KitProp
	p.global_position = Seating.spot(ch) - ch.global_basis.z * 0.5
	p.velocity = Vector3.ZERO
	p.rotation.y = atan2(-ch.global_basis.z.x, -ch.global_basis.z.z)
	await physics_frames(2)
	p.seat.use()
	await physics_frames(10)
	check(p.seat.seated() and ch.seated == p, "sat in the south chair (%s)" % p.seat.report())
	f.cards.speed = 6.0
	var dealt := await wait_until(func() -> bool: return f.daybook.you_at_hand() or f.murder != null, 60 * 90)
	check(dealt, "a hand dealt you (%s)" % f.cards.state)
	check(f.murder == null, "not in your first hand (%s)" % f.cards.state)
	var began := await wait_until(func() -> bool: return f.murder != null, 60 * 150)
	check(began, "the murder starts once you've a hand played and the next's under way (%s, %d played)" % [f.cards.state, f._your_hands])
	check(f._your_hands >= 1, "after a hand played with you (%d)" % f._your_hands)
	if f.murder != null:
		f.murder.reset()
