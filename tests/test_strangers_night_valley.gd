extends "res://tests/test_strangers_valley.gd"
## The jailed stranger's friends (#2292, StrangersNight) in the valley, bodies, doors and all, the night's own clock run short:
## - nobody by: they walk in, call to him, kick the front door off its lock, open the gate and his cell with the deputy's ring
##   and walk him out; the door, the gate and the book say so after a save; those who heard it and came out to look have it;
## - the deputy in the doorway: told to shift, he won't, and they go without him;
## - a gun on him: he gets clear and they go on with it; back in the way with no stomach to fire, they go;
## - "Wait there, I'll get him": they wait; let go to them, they're off with him and there's no door broken;
## - told no with him half out, they leave him, and he's the deputy's again;
## - it comes to shooting: that's how it's told;
## - asleep in the jail you wake before they come.

const HARVE := &"stranger_harve"
const CULLEN := "stranger_cullen"
const NEWT := "stranger_newt"
var shut := {}


func test_an_evening_each_way() -> void:
	pass  # (test_strangers_valley.gd's)


func _night() -> StrangersNight:
	return _st().night


func _f() -> Dictionary:
	return _st().d.friends


## Harve in the jail, `off` got clear with their guns, and it's the hour; the jail shut up as it is of a night.
func _jail(off: Array, luck := 1.0) -> HumanBody:
	var st := _st()
	var vf := valley.folk
	_mend()
	for k: String in vf.law.kept.keys():
		var was := vf.law.taken_out(k)
		if was != null:
			was.queue_free()
	await _at(4, 22.0)
	_away()
	st.had[0] = "ran"
	st.visit = st._fresh({"day": vf.town_day(), "h": 19.3, "men": [String(HARVE)] + off})
	st._put_man(HARVE, vf.law.jail_door() + Vector3(0, 0, -3), vf.law.jail_door())
	var m := st.man(HARVE)
	st._brain(HARVE)._surrender()
	st._brain(HARVE).arrested_by = player
	st.visit.taken = [String(HARVE)]
	vf.law.jailed(m, player)
	st.visit.merge({"off": off, "armed": off, "phase": "going"}, true)
	st._settle("taken")
	for id: String in _night().owed.luck:
		_night().owed.luck[id] = luck
	vf.happen.log.clear()
	return m


## The jail's doors as they hang of a night (a game that's loaded is built anew; this one's still standing).
func _mend() -> void:
	for d: DoorLeaf in Doors.find(get_tree()).leaves:
		d.kick = null
	Doors.find(get_tree()).load_dict(shut)


func _hour() -> void:
	await _at(int(_night().owed.day), float(_night().owed.h) + 0.01)


func _phase(k: String, s := 40.0) -> bool:
	return await _till(func() -> bool: return _st().h.get("phase", "") == k, s)


func _why(s := 40.0) -> String:
	await _till(func() -> bool: return _st().visit.get("why", "") != "" or _st().visit.is_empty(), s)
	return String(_st().visit.get("why", ""))


## Out on the walk, a few steps off the men at the front.
func _by_the_jail() -> void:
	player.global_position = _night()._out_pt([11.5, -3.0]) + Vector3.UP * 0.3
	player.look_at(_night()._out_pt([5.5, -2.4]) + Vector3.UP * 0.3)


func _in_the_door() -> void:
	player.global_position = _night()._out_pt([5.5, -0.5]) + Vector3.UP * 0.35


func _boot() -> void:
	StoryState.clear()
	ValleyFolk.murder_auto = false
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	player = get_tree().get_first_node_in_group(&"player") as Player
	StoryState.set_fact("nolaw.murder", "done")
	StoryState.set_fact("nolaw.morning", true)
	StoryState.set_fact("nolaw.deputy", true, 2, 9.0)
	await _at(4, 21.8)
	valley.folk.happen.due = []
	shut = bytes_to_var(var_to_bytes(Doors.find(get_tree()).save_dict()))
	_f().merge({"call_s": 9.0, "kick_s": 1.6, "keys_s": 1.0, "stand_s": 2.0, "guns_s": 6.0, "wait_s": 20.0, "town_stays_s": 3.0}, true)
	_f().spots.from = [[26.0, -6.0], [-24.0, -6.0]]
	_st().d.visit.say_s = 2.0


func test_the_night_each_way() -> void:
	await _boot()
	var vf := valley.folk
	var law := vf.law

	# Nobody by.
	var m := await _jail([CULLEN, NEWT])
	check(law.kept.size() == 1 and _night().leaf().lock == &"locked", "he's in there and the door's locked")
	await _hour()
	check(await _phase("call"), "they come to the jail %s" % [_st().report()])
	check(_st().men.keys().size() == 2 and not m.global_position.distance_to(law.cell_spot(0)[0]) > 1.0, "the two of them, and he's on his bunk")
	check(await _phase("door"), "nobody answers them, and they start on the door")
	check(await _phase("in"), "till it goes in %s" % [_log("friends_kick")])
	check(_log("friends_kick").size() >= 4 and _night().leaf().kick.burst, "it took some doing (%d kicks)" % _log("friends_kick").size())
	var out: Array = _st().visit.out.duplicate()
	check(out.size() > 0 and out.size() <= 2 and (_st().visit.heard as Array).size() > out.size(), "the town heard it: %s came to look, of %d" % [out, _st().visit.heard.size()])
	check(await _why() == "broke", "in and out with him %s" % [_st().report()])
	check(law.kept.is_empty() and not _night()._inside(m.global_position), "he's off the book, and out of the door")
	var gate := _night().leaf(_night()._pt([7.34, 0.61, 14.45]))
	check(gate != null and not gate.is_shut() and gate.lock != &"locked", "the gate stands open")
	var r := _story(&"strangers_broke")
	check(not r.is_empty() and not bool(r.harlan), "it's told, and not as the deputy's %s" % [r])
	check(vf.news.version_of(StringName(String(out[0])), int(r.get("id", 0))).get("who", &"") != &"", "by one who saw them")
	check(await _gone(), "they're gone, he with them %s" % [_st().report()])
	await _none_left("broken out")
	check(await _till(func() -> bool: return vf.state.get(StringName(String(out[0]))) != &"called", 20.0), "and %s has his night back" % out[0])
	var kept := bytes_to_var(var_to_bytes(Doors.find(get_tree()).save_dict())) as Dictionary
	_mend()
	check(not _night().open_in_front(), "(a door as it was)")
	Doors.find(get_tree()).load_dict(kept)
	check(_night().open_in_front() and not gate.is_shut(), "after a load the door's broken and the gate's open")

	# In the doorway.
	await _jail([CULLEN], 0.0)
	_f().guns_at = 9.0
	await _hour()
	check(await _phase("call"), "one by himself")
	_by_the_jail()
	check(await _till(func() -> bool: return bool(_st().h.get("asked", false)), 6.0), "the deputy's by, and he's asked for him")
	_in_the_door()
	check(await _why() == "sent", "he won't shift, and they go without him %s" % [_log("friends_stopped")])
	check(law.kept.has(String(HARVE)) and not _night().open_in_front(), "he's in there still, and the door's whole")
	check(bool(_story(&"strangers_held").get("harlan", false)), "and that's the deputy's doing")
	check(await _gone(), "off he goes")
	_f().guns_at = 0.2

	# A gun on him.
	await _jail([CULLEN])
	_f().fires_at = 9.0
	await _hour()
	check(await _phase("door"), "at the door again")
	_by_the_jail()
	await physics_frames(30)
	check(_night().escalates(player), "he won't be told")
	check(_st().rough.gunned() and await _till(func() -> bool: return not _st().man(StringName(CULLEN)).gun_holstered, 3.0), "his gun's out")
	check(vf.happen.trouble.options(player)[0] == "easy", "and a word's got to be a soft one")
	_away()
	check(await _till(func() -> bool: return not _st().rough.gunned(), 3.0) and _st().visit.get("why", "") == "", "you get clear, and he goes on with it")
	_in_the_door()
	check(await _why() == "sent", "stood in it again: he hasn't the stomach to fire, and goes %s" % [_log("friends_shoot_or_go")])
	check(shots == 0, "without a shot")
	check(await _gone(), "gone")
	_f().fires_at = 0.5

	# Let go to them.
	m = await _jail([CULLEN, NEWT])
	await _hour()
	check(await _phase("call"), "they come")
	_by_the_jail()
	check("fetch_him" in vf.happen.trouble.options(player), "you can say you'll get him")
	check(vf.happen.trouble.word(player, "fetch_him").get("answer", "") == "waits", "they'll wait")
	await physics_frames(60 * 12)
	check(_st().h.get("phase", "") == "call" and not _night().leaf().kick, "and do")
	player.global_position = law.cell_door() + Vector3.UP * 0.05
	law.shouted(player)
	check(law.kept.is_empty(), "he's let go")
	check(await _why() == "handed", "they have him %s" % [_st().report()])
	check(not _night().open_in_front() and bool(_story(&"strangers_handed").get("harlan", false)), "no door's broken, and it's told as it was")
	check(await _gone(), "and all go")
	await _none_left("handed over")

	# Told no with him half way out.
	m = await _jail([CULLEN])
	await _hour()
	check(await _phase("out", 80.0), "in, and got him")
	await physics_frames(60)
	_night().give_up(player)
	check((m.get_node(^"Brain") as OutlawBrain).arrested_by == player and _story(&"strangers_held").get("day", 0) == 4, "left behind, he's the deputy's again")
	check(law.jailed(m, player) != "" and _night().leaf(_night()._cell_door(HARVE)).lock == &"locked", "and his cell's shut on him")
	check(await _gone(), "his friend's gone %s" % [_st().report()])

	# It comes to shooting.
	await _jail([CULLEN])
	await _hour()
	check(await _phase("door"), "and once more")
	_by_the_jail()
	await physics_frames(20)
	_night().escalates(player)
	_night()._fire(player)
	check(await _till(func() -> bool: return shots > 0, 12.0), "he fires")
	check((_st().visit.get("woke", []) as Array).has("shot"), "and the town's awake")
	var b := _st()._brain(StringName(CULLEN))
	b._surrender()
	check(await _why() == "broken" or _st().visit.get("why", "") == "fight", "he's had enough %s" % [_st().report()])


## Asleep in the jail itself.
func test_you_wake_in_the_jail() -> void:
	await _boot()
	await _jail([CULLEN])
	check(_night().wakes_in_h(player.global_position) < 0.0, "not from down the street")
	var bed := _night()._pt([1.4, 0.61, 11.6])
	var till := _night().wakes_in_h(bed)
	check(till > 0.0 and till < 1.3, "in the jail's own bed, they wake you as they come (%.2f h)" % till)
	_night().owed.luck[CULLEN] = -20.0
	check(_night().wakes_in_h(bed) < 0.0, "nobody coming, nothing wakes you")
	_night().owed.luck[CULLEN] = 1.0
	player.global_position = bed + Vector3(1.0, 0.05, 0.0)
	for b: Node in get_tree().get_nodes_in_group(&"beds"):
		if (b as Node3D).global_position.distance_to(bed) < 2.5:
			player.rotation.y = HumanBody.yaw_toward(player.global_position, (b as Node3D).global_position)
	await physics_frames(5)
	var sl := player.get(&"sleep") as PlayerSleep
	if not check(sl != null and sl.bed_here() != null, "there's a bed there"):
		return
	check(await sl.sleep(), "you lie down (%s)" % sl.refused)
	check(bool(sl.last.get("woken", false)) and absf(valley.folk.happen.night_hour() - float(_night().owed.get("h", 0.0))) < 0.2 or _night().on(), "and it's that night yet %s" % [sl.last])
	check(await _phase("call"), "with them at the front")
