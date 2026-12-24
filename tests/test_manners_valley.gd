extends TestCase
## The manners list's acts in the valley (#1274, TownManners, MannersAct): the men do them with their own
## bodies, walking there, in saloon B's bar room on an ordinary evening (day 2, no murder):
## - Earl's chair sat in before he comes: the barkeep warns you, Earl stands over you till you get up;
## - a chair at the card table knocked over: a man walks to it, carries it back and it stands where it
##   stood, a chair again;
## - a man's spot at the bar taken as he comes to it: the rancher (a hothead) crowds you, then shoves you
##   out of it;
## - a kindness owed from yesterday: at the bar, the barkeep sets a drink before you unasked;
## - mud on your boots on his boards: the barkeep wipes your prints, and your next drink costs more.
## (The decisions, the memory and the save are test_manners.gd's, on the social lab's town.)

var holder: Node
var valley: ValleyWorld
var said: Array = []


func before_each() -> void:
	said = []
	if not Events.spoke.is_connected(_on_spoke):
		Events.spoke.connect(_on_spoke)


func after_each() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	ValleyFolk.murder_auto = true
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _on_spoke(who: Node, text: String) -> void:
	said.append([who, text])


func _valley(hour: float) -> void:
	ValleyFolk.murder_auto = false
	StoryState.clear()
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var c := valley.get_node(^"DayCycle") as DayCycle
	c.day = 3  # an ordinary day (a Monday: day 2 is a Sunday, #1832)
	c.set_time(hour)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(60 * 4)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _m() -> TownManners:
	return valley.folk.manners


func _man(id: StringName) -> HumanBody:
	return valley.folk.folk_man(id)


func _said_by(id: StringName, lines: Array) -> bool:
	var m := _man(id)
	return said.any(func(x: Array) -> bool: return x[0] == m and lines.has(String(x[1])))


func _words(id: String) -> Array:
	return TownScript.words(id)


## Up to `s` seconds for `cond` to hold.
func _until(cond: Callable, s: float) -> bool:
	var n := int(s * 60.0)
	for i in n:
		if cond.call():
			return true
		await physics_frames(1)
	return cond.call()


func _face(p: Player, at: Vector3) -> void:
	var to := at - p.global_position
	p.rotation.y = atan2(-to.x, -to.z)


func test_earl_stands_over_you_in_his_chair() -> void:
	await _valley(18.8)  # (before Earl's come in: 19.0, #1944)
	var chair := valley.folk.props.get("chair_w") as KitProp
	check(chair != null and chair.seated == null, "Earl's chair, free")
	if chair == null:
		return
	var p := _player()
	p.global_position = Seating.spot(chair) + chair.global_basis.z.normalized() * 0.6
	await physics_frames(2)
	check(p.seat.sit(chair), "you sit in it")
	check(await _until(func() -> bool: return _said_by(&"barkeep", _words("manners.earls_chair.warn")), 6.0), "the barkeep warns you")
	var c := valley.get_node(^"DayCycle") as DayCycle
	c.set_time(19.05)
	var earl_over := func() -> bool:
		var e := _man(&"earl")
		return e != null and _m().acts.any(func(x: MannersAct) -> bool: return x.man == e and x.kind == "stand_over" and x.phase == &"over")
	check(await _until(earl_over, 90.0), "Earl comes and stands over you")
	var e := _man(&"earl")
	if e == null:
		return
	check(e.global_position.distance_to(chair.global_position) < 1.3, "beside his chair (%.2f m)" % e.global_position.distance_to(chair.global_position))
	check(_said_by(&"earl", _words("manners.earls_chair.over")), "'You're in my chair.'")
	check(not _m().holds(&"earl", TownManners.HARLAN, "earls_chair").is_empty(), "he holds it")
	p.seat.stand()
	check(await _until(func() -> bool: return chair.seated == e, 30.0), "up out of it, Earl sits in his chair")


func test_a_knocked_chair_is_carried_back() -> void:
	await _valley(20.6)
	var chair := valley.folk.props.get("chair_n") as KitProp
	check(chair != null and chair.seated == null and not chair.loose, "the north chair, free and standing")
	if chair == null:
		return
	await physics_frames(30)  # (its home noted on a look)
	check(chair.has_meta(&"home"), "where it stands, noted")
	var home: Transform3D = chair.get_meta(&"home", chair.global_transform)
	var p := _player()
	# Beside it, on the open floor (#1752: 1.2 m along its facing put you under the card table, its top 0.76 m up
	# and the next chair's seat 0.3 m off; in one order of the physics' bodies you were pressed down through the
	# boards, fell, broke your back and woke six hours on, the man carrying it put away by the clock's jump).
	p.global_position = chair.global_position + chair.global_basis.x.normalized() * 1.2
	_face(p, chair.global_position)
	await physics_frames(60)  # (the table's men see you there)
	Events.deed.emit(p, &"damage", null, chair.global_position)
	chair.go_loose(Vector3.ZERO, -chair.global_basis.z * 25.0, chair.global_position + Vector3.UP * 0.6)
	await physics_frames(60)
	var act_on := func() -> bool: return _m().acts.any(func(x: MannersAct) -> bool: return x.kind == "carry_back")
	check(await _until(act_on, 6.0), "a man goes to put it back (%s)" % [_m().log.slice(-3)])
	var back := func() -> bool: return not chair.loose
	check(await _until(back, 60.0), "it stands again (%s, ended %s)" % [_m().acts.map(func(x: MannersAct) -> String: return x.describe()), _m().ended])
	check(chair.global_position.distance_to(home.origin) < 0.15, "where it stood (%.2f m off)" % chair.global_position.distance_to(home.origin))
	check(chair.get_members().all(func(m: StructureMember) -> bool: return not m.broken), "a whole chair")
	check(chair.rubble.all(func(r: RigidBody3D) -> bool: return not is_instance_valid(r) or r.is_queued_for_deletion()), "no pieces left on the floor")
	check(_m().log.any(func(x: Array) -> bool: return x[0] == "chair_knocked" and x[1] == TownManners.HARLAN), "answered as yours")


func test_the_rancher_shoves_you_out_of_his_spot() -> void:
	await _valley(19.2)  # (before he comes to the bar: 19.3)
	var sp := valley.folk.roster.spot("bar_north")
	var at: Vector3 = valley.folk.roster.spot_point(sp)[0]
	var p := _player()
	p.global_position = at
	_face(p, valley.folk.roster.spot_point(sp)[1])
	(valley.get_node(^"DayCycle") as DayCycle).set_time(19.35)
	var crowd := func() -> bool: return _m().acts.any(func(x: MannersAct) -> bool: return x.kind == "crowd" and x.phase != &"go")
	var got := await _until(crowd, 120.0)
	check(got, "the rancher comes and crowds you (%s)" % [_m().log.slice(-3)])
	if not got:
		return
	p.global_position = at  # (stood your ground)
	var r := _man(&"rancher")
	check(r != null and r.global_position.distance_to(p.global_position) < 1.0, "close")
	var shoved := func() -> bool: return Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() > 0.3
	check(await _until(shoved, 15.0), "shoved out of it (%s, ended %s, %.2f m off)" % [_m().acts.map(func(x: MannersAct) -> String: return x.describe()),
			_m().ended, Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length()])
	await physics_frames(60)
	var off := Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length()
	check(off < 1.5, "a step or two, not across the room (%.2f m)" % off)
	check(_said_by(&"rancher", _words("manners.bar_spot.shove")) or _said_by(&"rancher", _words("manners.bar_spot")), "with a word")


func test_a_kindness_brings_a_drink_unasked() -> void:
	await _valley(20.6)
	var p := _player()
	_m().kindness(p, "round")
	var e: Dictionary = _m().held["barkeep"]["harlan"]["kindness"]
	e.day = int(e.day) - 1  # (yesterday's)
	e.said = int(e.said) - 1
	var bar := valley.folk.service
	var at := bar.customer_spot()
	check(not at.is_empty(), "a place at the bar")
	if at.is_empty():
		return
	var n := bar.served.size()
	p.global_position = at[0]
	_face(p, at[1])
	check(await _until(func() -> bool: return bar.served.size() > n, 12.0), "a glass set down before you, unasked")
	check(_said_by(&"barkeep", _words("manners.kindness")), "'On the house.'")
	check(bool(_m().held["barkeep"]["harlan"]["kindness"].given), "and that's it given")


func test_mud_tracked_in_is_wiped_and_dearer() -> void:
	await _valley(20.6)
	var p := _player()
	var marks := FloorMarks.find(get_tree())
	var at := valley.folk.service.customer_spot()
	check(marks != null and not at.is_empty(), "the boards and the bar")
	if marks == null or at.is_empty():
		return
	# In at the bar with muddy boots, before him: dirt shed round where you stand.
	p.global_position = at[0]
	_face(p, at[1])
	await physics_frames(2)
	var fwd := -p.global_basis.z
	fwd.y = 0.0
	for i in 6:
		marks.add_dirt(p.global_position - fwd.normalized() * (0.4 + 0.25 * i), 40.0, 0.8)
	await physics_frames(90)  # (the barkeep's eyes on you)
	_m().broke("tracked", p, p.global_position, {})
	var wiping := func() -> bool: return _m().acts.any(func(x: MannersAct) -> bool: return x.kind == "wipe" and x.phase == &"wipe")
	var mess := marks.mess(p.global_position, 1.5)
	check(await _until(wiping, 30.0), "the barkeep comes round and wipes your prints (%s, ended %s)" % [_m().log.slice(-2), _m().ended])
	check(await _until(func() -> bool: return float(marks.mess(p.global_position, 1.5).get("dirt", 0.0)) < float(mess.get("dirt", 0.0)) * 0.9, 20.0),
			"less on the boards")
	check(_m().surcharge() == 5, "your next drinks five cents dearer (%d)" % _m().surcharge())


# --- Blows in the house (#2206) ------------------------------------------------------------------------------

## A man in the room who isn't the barkeep, awake and on his feet.
func _a_man_in_the_room() -> HumanBody:
	for id: StringName in valley.folk.room.ins:
		var m := _man(id)
		if id != BarService.BARKEEP and m != null and m.physiology.is_conscious() and not m.limp \
				and valley.folk.state.get(id) == &"in":
			return m
	return null


func _strike(p: Player, m: HumanBody) -> void:
	Events.deed.emit(p, &"hit_fist", m, m.global_position + Vector3.UP * 1.5)


func test_a_fight_you_start_in_the_house_gets_you_put_out() -> void:
	await _valley(20.0)
	var p := _player()
	var m := _a_man_in_the_room()
	var bk := _man(BarService.BARKEEP)
	check(m != null and bk != null, "a man in the room, and the barkeep")
	if m == null or bk == null:
		return
	var room := valley.folk.room
	var side := room.centre() - m.global_position  # (the room's side of him: the other's the counter)
	side.y = 0.0
	p.global_position = m.global_position + side.normalized() * 0.9
	_face(p, m.global_position)
	await physics_frames(30)
	# One blow: warned, a beat after, and nothing more.
	_strike(p, m)
	check(room.hushed(m.global_position), "a fist is the room's trouble: it hushes")
	check(valley.folk.overheard == null or valley.folk.overheard.free_man(m.person_id, 0.0) == null, "nobody starts a chat through it")
	var warned := func() -> bool: return _said_by(BarService.BARKEEP, _words("manners.fists"))
	check(await _until(warned, 8.0), "the barkeep warns you (%s)" % [_m().log.slice(-2)])
	check(not _m().barred(), "one blow isn't the door")
	# You go on hitting him: told out, and the barkeep comes round the bar to you.
	for i in 3:
		_strike(p, m)
		await physics_frames(20)
	check(_m().barred(), "four blows in a fight you started: told out (%s)" % [_m().log.slice(-2)])
	var told := func() -> bool: return _said_by(BarService.BARKEEP, _words("manners.fists.more"))
	check(await _until(told, 5.0), "and he says so")
	var act := func() -> MannersAct:
		for x: MannersAct in _m().acts:
			if x.kind == "put_out":
				return x
		return null
	check(act.call() != null, "he comes for you (%s)" % [_m().ended])
	# Nothing's poured for you.
	var o := valley.folk.service.order(p, &"whiskey")
	check(not o.ok and String(o.why) in ["barred", "held", "away"], "no drink (%s)" % o.why)
	# Stood your ground: he shoves you towards the door till you're out of the room.
	var door: Vector3 = valley.folk.places.points[&"saloon"]
	var from := Vector2(p.global_position.x - door.x, p.global_position.z - door.z).length()
	var shoved := func() -> bool: return act.call() != null and (act.call() as MannersAct).shoves >= 2
	check(await _until(shoved, 40.0), "he shoves you (%s, %s)" % [_m().acts.map(func(x: MannersAct) -> String: return x.describe()), _m().ended])
	await physics_frames(60)
	var now := Vector2(p.global_position.x - door.x, p.global_position.z - door.z).length()
	check(now < from - 1.0, "towards the door (%.1f m from it, was %.1f)" % [now, from])
	check(_said_by(BarService.BARKEEP, _words("manners.barred.go")) or _said_by(BarService.BARKEEP, _words("manners.barred.shove")), "with a word")
	var out := func() -> bool: return not room.inside(p.global_position)
	check(await _until(out, 70.0), "and out of the room (%.1f m from the door; %s)" % [Vector2(p.global_position.x - door.x, p.global_position.z - door.z).length(), _m().ended])
	await physics_frames(30)
	check(act.call() == null, "out, he lets you be (%s)" % [_m().ended])
	# The night's kept, and saved; the morning's another day.
	var kept := TownManners.new(null, {})
	kept.from_dict(JSON.parse_string(JSON.stringify(_m().to_dict())))
	var e: Dictionary = ((kept.held.get("barkeep", {}) as Dictionary).get("harlan", {}) as Dictionary).get("fists_more", {})
	check(int(e.get("barred", -1)) == valley.folk.town_day(), "barred tonight, through a save (%s)" % [e])
	var c := valley.get_node(^"DayCycle") as DayCycle
	c.day += 1
	c.set_time(18.0)
	await physics_frames(5)
	check(not _m().barred(), "tomorrow he pours for you again")


func test_hitting_back_is_not_the_house_s_quarrel() -> void:
	await _valley(20.0)
	var p := _player()
	var m := _a_man_in_the_room()
	check(m != null, "a man in the room")
	if m == null:
		return
	p.global_position = m.global_position + Vector3(0.9, 0.0, 0.0)
	await physics_frames(10)
	Events.deed.emit(m, &"hit_fist", p, p.global_position + Vector3.UP * 1.5)  # he swings first
	await physics_frames(20)
	for i in 5:
		_strike(p, m)
		await physics_frames(10)
	await physics_frames(120)
	check(not _m().barred(), "he came at you first: you're not told out for it")
	check(not _m().log.any(func(x: Array) -> bool: return String(x[0]).begins_with("fists")), "the barkeep holds nothing of it (%s)" % [_m().log.slice(-2)])
