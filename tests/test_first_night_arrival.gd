extends TestCase
## The first night's arrival at saloon B (#810 step 1; Sean: "the sound builds as you walk ... louder
## the closer you get, muffled through the boards. When the door opens, it's suddenly loud and all
## around you"; "every laugh comes from someone"):
## - the talk builds down Main Street: the room's murmur (RoomMurmur, placed at the men talking) and
##   the band heard louder at every step nearer, through the boards (a muffled bus) from the street,
##   clear through the open corner doors, and in the room on every side of you;
## - a laugh heard from the street is one man's, at his mouth, muffled; inside, the same room's laughs
##   ring in it unmuffled; a man laughs only with company;
## - trouble in the room: the murmur falls with the men as they turn to look.

var holder: Node
var valley: ValleyWorld


func before_each() -> void:
	ValleyFolk.murder_auto = false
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


## Saloon B's corner doors, in its own space: their middle, and out through them (BuildingOpenings'
## `_corner_frame`: from [10.36, 0.1] to [12.7, 2.44]).
const DOOR_MID := Vector2(11.53, 1.27)
const OUT := Vector2(0.7071, -0.7071)


## A point in saloon B's space ([a, b]) on the ground outside (the street) or its floor inside.
func _at(a: float, b: float, inside: bool) -> Vector3:
	var f := valley.folk
	var p := f.hall_point("saloon", [a, 0.95, b])
	p.y = f.floor_under(p.x, p.z, p.y) if inside else f.ground(p.x, p.z)
	return p


## The player stood at `at`, looking at `to`; a few frames for the ears and the loops to be placed.
func _put(at: Vector3, to: Vector3) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	p.rotation.y = atan2(-(to.x - at.x), -(to.z - at.z))
	await physics_frames(24)


func _ears() -> Vector3:
	return GameAudio.ears_of(valley).global_position


## Night 1 in the room (No Law's bold night): the clock at `h`, the folk placed, a few seconds on.
func _night(h: float) -> SaloonRoom:
	var f := valley.folk
	(valley.get_node(^"DayCycle") as DayCycle).set_time(h)
	await physics_frames(1)
	f._look = 0.0
	await physics_frames(60 * 6)
	return f.room


## The band's parts sounding, summed by power at the ears (dB; -80 when none).
func _band_db(ears: Vector3) -> float:
	var band := valley.folk.band
	var power := 0.0
	if band == null:
		return -80.0
	for id: StringName in band.players:
		var p: AudioStreamPlayer3D = band.players[id].sound
		if p.volume_db > -60.0:
			power += db_to_linear(GameAudio.heard_db(p, ears)) ** 2
	return linear_to_db(sqrt(power)) if power > 0.0 else -80.0


func _loops(m: RoomMurmur) -> Array:
	return m.groups.filter(func(g: Dictionary) -> bool: return (g.sound as AudioStreamPlayer3D).playing)


func test_the_talk_builds_down_the_street() -> void:
	var door_out := DOOR_MID + OUT * 2.4
	# Far down Main Street, the corner doors at the end of the walk (the street ~6 m out from the front).
	await _put(_at(door_out.x - 90.0, -6.0, false), _at(door_out.x, -6.0, false))
	var room: SaloonRoom = await _night(20.4)
	var m := room.murmur
	check(m != null and is_instance_valid(m), "the room has its murmur")
	if m == null:
		return
	await physics_frames(60 * 2)
	var loops := _loops(m)
	print("  in: %d, talking %d; loops %s" % [room.ins.size(), m.talkers().size(),
			m.groups.map(func(g: Dictionary) -> String: return "%d men %.1f dB" % [(g.men as Array).size(), (g.sound as AudioStreamPlayer3D).volume_db])])
	check(loops.size() >= 2, "a full room's murmur plays from two places or more (%d)" % loops.size())
	# Each loop sits among the men it's made of.
	for g: Dictionary in loops:
		var near := false
		for id: StringName in g.men:
			var man := valley.folk.folk_man(id)
			near = near or (man != null and Vector2(man.global_position.x, man.global_position.z).distance_to(
					Vector2((g.sound as Node3D).global_position.x, (g.sound as Node3D).global_position.z)) < 4.0)
		check(near, "a loop is among its men (%s)" % [g.men])

	# The walk: 90, 50, 25 and 10 m down the street, outside the doors, through them, at the bar.
	var stops := [
		["90 m", _at(door_out.x - 90.0, -6.0, false), false],
		["50 m", _at(door_out.x - 50.0, -6.0, false), false],
		["25 m", _at(door_out.x - 25.0, -6.0, false), false],
		["10 m, by the front", _at(door_out.x - 10.0, -4.0, false), false],
		["at the doors", _at(DOOR_MID.x + OUT.x * 0.9, DOOR_MID.y + OUT.y * 0.9, false), false],
		["in the doorway", _at(DOOR_MID.x - OUT.x * 0.5, DOOR_MID.y - OUT.y * 0.5, true), true],
		["among them", Vector3.INF, true],
	]
	var last := -INF
	var last_band := -INF
	var walled_out := 0
	var out_db := -INF
	for i in stops.size():
		var s: Array = stops[i]
		var to := _at(DOOR_MID.x, DOOR_MID.y, true) if i < 5 else _at(3.0, 8.0, true)
		var at: Vector3 = s[1]
		if at == Vector3.INF:
			# In the room among the men talking (the middle of them, on the floor).
			at = Vector3.ZERO
			for id: StringName in m.talkers():
				at += valley.folk.folk_man(id).global_position
			at /= maxi(m.talkers().size(), 1)
			at.y = valley.folk.floor_under(at.x, at.z, at.y)
		await _put(at, to)
		var ears := _ears()
		var db := m.heard_db(ears)
		var band_db := _band_db(ears)
		var buses := _loops(m).map(func(g: Dictionary) -> String: return String((g.sound as AudioStreamPlayer3D).bus))
		print("  %-20s murmur %6.1f dB  band %6.1f dB  %s" % [s[0], db, band_db, buses])
		check(db > last, "%s: the murmur's louder than the step before (%.1f over %.1f)" % [s[0], db, last])
		if i >= 1 and band_db > -80.0 and last_band > -80.0:
			check(band_db > last_band - 1.0, "%s: the band no quieter (%.1f after %.1f)" % [s[0], band_db, last_band])
		last = db
		last_band = band_db
		if i <= 3:
			out_db = db
			if buses.all(func(b: String) -> bool: return b.ends_with("Muffled")):
				walled_out += 1
		if bool(s[2]):
			check(buses.all(func(b: String) -> bool: return not b.ends_with("Muffled")), "%s: nothing between you and the talk (%s)" % [s[0], buses])
		if i == stops.size() - 1:
			check(buses.all(func(b: String) -> bool: return b == "Room"), "in the room it rings in it (%s)" % [buses])
			# All round you: the loops on more than one side.
			var widest := 0.0
			for a: Dictionary in _loops(m):
				for b: Dictionary in _loops(m):
					var va := ((a.sound as Node3D).global_position - ears) * Vector3(1, 0, 1)
					var vb := ((b.sound as Node3D).global_position - ears) * Vector3(1, 0, 1)
					widest = maxf(widest, rad_to_deg(va.angle_to(vb)))
			check(widest >= 90.0, "among them the talk's all round you (the loops %.0f° apart)" % widest)
	check(walled_out >= 3, "down the street it comes through the boards (muffled at %d of 4 stops)" % walled_out)
	check(last - out_db >= 10.0, "through the doors it's suddenly loud (%.1f dB over 10 m out)" % (last - out_db))


func test_a_laugh_is_one_mans_and_the_hush_takes_the_talk() -> void:
	var door_out := DOOR_MID + OUT * 2.4
	await _put(_at(door_out.x - 25.0, -6.0, false), _at(door_out.x, -6.0, false))
	var room: SaloonRoom = await _night(20.4)
	var f := valley.folk
	await physics_frames(60)
	# A laugh from the street: his, at his mouth, through the boards.
	var who := &""
	for id: StringName in room.ins:
		if room.can_do(id) and room.company(id, 3.0) > 0 and room._fits(id, ["drink", "talk", "play"]):
			who = id
			break
	check(who != &"", "a man in the room with company can laugh")
	if who == &"":
		return
	check(room.start("laugh", who), "%s laughs" % who)
	var b: Dictionary = room.log[-1]
	var man := f.folk_man(who)
	var p: AudioStreamPlayer3D = b.get("player")
	check(String(b.get("by", "")) == String(who) and b.what == &"laugh", "the laugh's in the log as his (%s)" % [b])
	check(p != null, "its sound is placed")
	if p != null:
		var mouth := man.global_transform * Vector3(0.0, 1.58, -0.12)
		check(p.global_position.distance_to(mouth) < 0.3, "at his mouth (%.2f m off)" % p.global_position.distance_to(mouth))
		check(String(p.bus).ends_with("Muffled"), "heard through the boards from the street (%s)" % p.bus)
	var brain := man.get_node(^"Brain") as CivilianBrain
	check(brain.bit == b, "and he's laughing (%s)" % [brain.bit])
	# Nobody laughs alone at nothing: the director's laughs all had company.
	for e: Dictionary in room.log:
		if e.what == &"laugh" and not e.has("of"):
			check(room.company(StringName(String(e.by)), 3.0) > 0, "%s laughed with company" % e.by)

	# In the room: the next man's laugh rings in it, unmuffled.
	await _put(_at(5.5, 5.0, true), _at(3.0, 8.0, true))
	await physics_frames(60 * 4)
	var other := &""
	for id: StringName in room.ins:
		if id != who and room.can_do(id) and room.company(id, 3.0) > 0 and room._fits(id, ["drink", "talk", "play"]) and room._may_again("laugh", id):
			other = id
			break
	if other != &"" and room.start("laugh", other):
		var p2: AudioStreamPlayer3D = room.log[-1].get("player")
		check(p2 != null and p2.bus == &"Room", "inside, his laugh rings in the room (%s)" % (p2.bus if p2 else &"none"))

	# Trouble: a gun out at the bar; the men turn and the murmur falls with them.
	var m := room.murmur
	var before := m.heard_db(_ears())
	Events.deed.emit(_player(), &"draw", null, _player().global_position)
	var low := before
	for i in 60 * 3:
		await physics_frames(1)
		low = minf(low, m.heard_db(_ears()))
	print("  the murmur at the bar %.1f dB; a gun out: down to %.1f dB (talking %d)" % [before, low, m.talkers().size()])
	check(before > -40.0, "the room's talking before (%.1f dB)" % before)
	check(low < before - 20.0, "the talk falls away with the men turning (%.1f to %.1f dB)" % [before, low])
	Events.deed.emit(_player(), &"holster", null, _player().global_position)
