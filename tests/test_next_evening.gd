extends TestCase
## The next evening answers the night before (#1679; DESIGN §2 pillar 6; #1499's blind playtest, row 13): a ball
## fired into saloon B's wall over the heads at night, you stood on at the bar, far across the room from the hole,
## and the clock on to the next evening without your going off. Then:
## 1. A regular points at the hole and tells it, though it's across the room from you (ShotHoles: the teller near
##    you, the hole within `tell_m` of him; it used to need *you* within 7 m of it).
## 2. A man afraid or cold of you acts it (TownRegard: steps clear or turns a shoulder), though he showed you his
##    regard the night before and you never went off (a show was once a pass; now again on a new band or day, and
##    a cold or afraid man again every `again_s`).

var _murder_was := ValleyFolk.murder_auto
var holder: Node
var valley: ValleyWorld


func before_each() -> void:
	if holder != null:
		return
	ValleyFolk.murder_auto = false
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func after_all() -> void:
	ValleyFolk.murder_auto = _murder_was


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _clock() -> DayCycle:
	return valley.get_node(^"DayCycle") as DayCycle


func _room() -> SaloonRoom:
	return valley.folk.room


## `h` o'clock (today, or `days` on), the room's men in.
func _evening(h: float, days := 0) -> void:
	_clock().day += days
	_clock().set_time(h)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(90)
	await wait_until(func() -> bool: return _room().ins.size() >= 3, 60 * 40)


## You at the rancher's place at the bar (`bar_north`), a ball fired from your eye into the room's farthest wall
## (2.4 m up, over the heads), as #1499's playtest did: the hole's news record, or {} if none.
func _shoot_from_bar() -> Dictionary:
	var room := _room()
	var p := _player()
	var pt: Array = valley.folk.spot_point(valley.folk.spot("bar_north"))
	p.global_position = pt[0]
	p.velocity = Vector3.ZERO
	await physics_frames(60 * 3)
	var eye := p.global_position + Vector3.UP * 1.55
	var space := p.get_world_3d().direct_space_state
	var best := {}
	for i in 16:
		var a := TAU * float(i) / 16.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		var q := PhysicsRayQueryParameters3D.create(eye, Vector3(eye.x, p.global_position.y + 2.4, eye.z) + dir * 30.0)
		q.exclude = [p.get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty() or not hit.collider is StructureMember or (hit.collider as StructureMember).kind == &"glass" \
				or not room.inside(hit.position, 0.6):
			continue
		if best.is_empty() or eye.distance_to(hit.position) > eye.distance_to(best.position):
			best = hit
	if best.is_empty():
		return {}
	var to: Vector3 = best.position - eye
	p.rotation.y = atan2(-to.x, -to.z)
	await physics_frames(20)  # (turned to it: the men see you as you are)
	var bal := get_tree().get_first_node_in_group(&"ballistics") as Ballistics
	var b := bal.fire(eye, to.normalized(), 260.0, 0.0146, 0.0114, [p.get_rid()])
	b.shooter = p
	await physics_frames(12)
	var hs := valley.folk.news.holes()
	return hs[-1] if not hs.is_empty() else {}


func test_the_hole_told_across_the_room_and_fear_shown_the_next_evening() -> void:
	await _evening(21.0)
	var r := await _shoot_from_bar()
	check(not r.is_empty(), "the hole is news")
	if r.is_empty():
		return
	var rid := int(r.id)
	var news := valley.folk.news
	var holes := valley.folk.holes
	var regard := valley.folk.regard
	var room := _room()
	var holders := news.versions.keys().filter(func(id: Variant) -> bool: return not news.version_of(StringName(String(id)), rid).is_empty())
	check(not holders.is_empty(), "men who saw you fire hold it")
	# You stand on at the bar, across the room from the hole, the rest of the evening: the room shows you its regard.
	var p := _player()
	var bar := p.global_position
	await physics_frames(60 * 8)
	check(bar.distance_to(r.at) > float(holes.d.get("hear_m", 7.0)),
			"you're further from the hole than a man's voice carries (%.1f m)" % bar.distance_to(r.at))
	var shown_then := regard.shown.keys()
	# The next evening, without your going off.
	var told_from: int = holes.log.size()
	await _evening(20.0, 1)
	p.global_position = bar
	p.velocity = Vector3.ZERO
	room.since_trouble = 999.0  # (the night between: the clock skipped it)
	var log_from: int = regard.log.size()
	await wait_until(func() -> bool: return holes.log.size() > told_from, 60 * 60)
	check(holes.log.size() > told_from, "a regular tells the hole, across the room from you (held back by: %s)" % holes.why)
	if holes.log.size() > told_from:
		var told: Dictionary = holes.log[told_from]
		var by := valley.folk.folk_man(StringName(told.by))
		check(by != null and by.global_position.distance_to(p.global_position) <= float(holes.d.get("hear_m", 7.0)) + 0.5,
				"told by a man near you (%s)" % told)
		check(told.text != "", "out loud: \"%s\"" % told.text)
	# A man afraid or cold of you acts it: steps clear, or turns a shoulder.
	var acted := func() -> Array:
		return regard.log.slice(log_from).filter(func(x: Array) -> bool: return x[1] in ["afraid", "cold"])
	await wait_until(func() -> bool: return not acted.call().is_empty(), 60 * 40)
	var shows: Array = acted.call()
	check(not shows.is_empty(), "a man afraid or cold of you shows it (shown the night before: %s; bands: %s)" % [shown_then,
			room.ins.map(func(id: StringName) -> String: return "%s %s" % [id, regard.band(id)])])
	if not shows.is_empty():
		check(shows[0][2] in ["clear", "turn"], "he keeps off or turns away (%s)" % [shows[0]])
	_clock().day -= 1
