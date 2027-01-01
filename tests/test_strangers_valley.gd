extends TestCase
## Strangers in town (#2279, TownStrangers) in the valley, bodies and all, the visit's own clock run short:
## - nobody by: they ride in, drink, lean in order from the bottle to their guns out (#2286: test_strangers_rough.gd has what goes wrong), and ride off with their horses;
##   who saw it tells it, and the doctor would have it against the deputy;
## - the deputy between them stops it (his standing still while they move doesn't), and it's told as his doing;
## - a word stops it sooner or later (`most_stops`), a drawn gun at once;
## - one taken comes, the rest go; he's in the jail till noon and then his cell's empty;
## - the hours passing with them in the saloon end it that night: nobody and nothing of theirs is left.

var holder: Node
var valley: ValleyWorld
var player: Player
var shots := 0


func after_each() -> void:
	Events.shot_fired.disconnect(_on_shot)
	ValleyFolk.murder_auto = true
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
	holder = null
	player = null
	await physics_frames(3)


func before_each() -> void:
	shots = 0
	Events.shot_fired.connect(_on_shot)


func _on_shot(_a: Variant = null, _b: Variant = null, _c: Variant = null, _d: Variant = null) -> void:
	shots += 1


func _at(day: int, hour: float) -> void:
	var clock := valley.get_node(^"DayCycle") as DayCycle
	clock.day = day
	clock.set_time(hour)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(60)


func _till(cond: Callable, s: float) -> bool:
	for i in int(s * 60.0):
		if cond.call():
			return true
		await physics_frames(1)
	return false


func _st() -> TownStrangers:
	return valley.folk.happen.strangers


## Out in the street, east of the town, his back to the saloon: they come and go when nobody sees it done.
func _away() -> void:
	player.rotation.y = -PI / 2.0
	player.global_position = player.clear_spot_near(valley.folk.places.at(&"jail_e_foot") + Vector3(60, 1, 0))


## A man in the room they'd lean on as a drinker (TownStrangers._victim's test).
func _a_drinker() -> bool:
	var vf := valley.folk
	for pid: StringName in vf.people:
		var m := vf.folk_man(pid)
		if m != null and _st()._in_room(m.global_position) and not vf.happen.trouble.is_woman(pid) and not m.limp \
				and vf.happen.doing(pid) in ["drink", "lean", "stand", "talk"] and vf.happen.is_free(pid):
			return true
	return false


## By the bar, out of everyone's way.
func _by_the_bar() -> void:
	player.global_position = valley.folk.roster.hall_point("saloon", [6.5, 0.95, 5.6]) + Vector3.UP * 0.05


func _come(ids: Array) -> bool:
	_st().had.clear()
	_away()
	await physics_frames(30)
	valley.folk.room.since_trouble = 100.0
	_st().come(ids)
	return await _till(func() -> bool: return _st().visit.get("phase", "") == "in", 20.0)


func _leaning() -> bool:
	return await _till(func() -> bool: return _st().h.get("lean", "") != "" and bool(_st().h.get("up", false)), 60.0)


func _gone() -> bool:
	_away()
	# (The whole evening and the walk out to their horses: ~88 s on main, ~92 s with #2154's street. It's that they go, not how fast.)
	return await _till(func() -> bool: return _st().visit.is_empty(), 120.0)


func _log(what: String) -> Array:
	return valley.folk.happen.log.filter(func(x: Array) -> bool: return x[0] == what)


func _story(verb: StringName) -> Dictionary:
	var of := valley.folk.news.records.filter(func(r: Dictionary) -> bool: return r.get("happen", &"") == verb)
	return of[-1] if not of.is_empty() else {}


func _none_left(when: String) -> void:
	await physics_frames(3)
	check(_st().men.is_empty() and _st().horses.is_empty(), "%s: no man or horse of theirs left" % when)
	check(valley.find_children("Horse_stranger_*", "", true, false).is_empty(), "%s: their horses are out of the world" % when)


func test_an_evening_each_way() -> void:
	StoryState.clear()
	ValleyFolk.murder_auto = false
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	player = get_tree().get_first_node_in_group(&"player") as Player
	StoryState.set_fact("nolaw.murder", "done")  # (with it still to be, its night has the town to itself: test_strangers.gd)
	StoryState.set_fact("nolaw.morning", true)
	StoryState.set_fact("nolaw.deputy", true, 2, 9.0)
	await _at(4, 19.2)
	var vf := valley.folk
	var hp := vf.happen
	hp.due = []
	hp.d.quiet_s = 0.0
	_st().d.visit.merge({"drink_s": 1.0, "lean_s": 6.0, "say_s": 2.0, "gap_s": 1.0, "short_gap_s": 1.0, "ask_s": 1.0}, true)

	# Nobody by.
	check(await _come(["stranger_harve", "stranger_lon"]), "they ride in %s" % [_st().report()])
	if not check(_st().horses.size() == 2, "on two horses"):
		return
	check(_st().men.keys().all(func(id: StringName) -> bool: return _st()._brain(id).relations.most == Relations.Stance.WARNING), "a shove won't have them draw")
	check(await _gone(), "and ride out %s" % [_st().report()])
	check(_log("strangers_did").map(func(x: Array) -> String: return x[1]) == ["unpaid", "place", "pester", "shove", "beat", "till", "guns"], "each worse than the last, to their guns out %s" % [_log("strangers_did")])
	check(not _story(&"strangers_till").is_empty() and not _story(&"strangers_guns").is_empty() and not _story(&"strangers_beat").is_empty(), "each told of")
	check(hp.money.log.any(func(e: Array) -> bool: return e[0] == "rode_off" and e[1] == "stranger_harve" and int(e[3]) > int(_st().card(&"stranger_harve").pocket_c)), "the till's gone with him %s" % [hp.money.log])
	shots = 0
	# (The rest of these are what stops them short of that.)
	_st().d.leans.order = ["unpaid", "place", "pester", "shove"]
	check(_st().had.values() == ["ran"], "nobody stopped them %s" % [_st().had])
	await _none_left("run its course")
	var r := _story(&"strangers_ran")
	check(not r.is_empty() and vf.news.version_of(BarService.BARKEEP, int(r.get("id", 0))).get("how", &"") == &"saw", "the barkeep saw it all %s" % [r])
	if r.is_empty():
		return
	check(vf.badge.job._remark_of(int(r.id), vf.news.version_of(BarService.BARKEEP, int(r.id))) == "strangers_ran", "it's against the deputy")

	# Asked, and he stands there: that's told of him, and worse.
	check(await _come(["stranger_harve", "stranger_lon"]), "the next lot")
	_by_the_bar()
	check(await _till(func() -> bool: return _st().visit.get("why", "") != "", 120.0), "their evening")
	check(int(_st().visit.get("stood", 0)) > 0, "he was asked and stood by %s" % [_st().report()])
	var seen := _story(&"strangers_watched")
	check(not seen.is_empty() and vf.badge.job._remark_of(int(seen.id), vf.news.version_of(BarService.BARKEEP, int(seen.id))) == "strangers_watched", "and it's told so %s" % [seen])
	check(await _gone(), "off they go")

	# Between them: not by standing still.
	# (Once a man's back at the bar for them to lean on, art's, #2313: the first evening ran to guns and the room's
	# men are walking back from down the street. With saloon B's steps moved the strangers' own walk is a few
	# metres shorter, and these two came while the miner was still 40 m off: nobody to pick on.)
	await _till(_a_drinker, 120.0)
	check(await _come(["stranger_virgil", "stranger_cullen"]), "others come")
	_by_the_bar()
	check(await _leaning(), "they start on the barkeep")
	await physics_frames(60)
	check(int(_st().visit.get("stops", 9)) == 0, "stood off by himself he's stopped nothing %s" % [_st().report()])
	check(await _till(func() -> bool: return _st().h.get("lean", "") == "place" and bool(_st().h.get("up", false)), 60.0), "then a drinker")
	var stops := int(_st().visit.get("stops", 0))
	var mid := (_st().man(_st().h.a).global_position + vf.folk_man(_st().h.w).global_position) * 0.5
	player.global_position = mid + Vector3.UP * 0.05
	check(await _till(func() -> bool: return int(_st().visit.get("stops", 9)) > stops, 2.0), "stepping between them stops it %s" % [_st().report()])
	_by_the_bar()
	# ... and a drawn gun sees them off if that didn't.
	if _st().visit.get("phase", "") == "in":
		_st().stopped(player, true)
	check(_st().visit.get("why", "") == "out", "they go %s" % [_st().report()])
	check(await _gone(), "they're gone")
	await _none_left("sent out")
	check(bool(_story(&"strangers_out").get("harlan", false)), "it's told as the deputy's doing %s" % [_story(&"strangers_out")])

	# Words: three at the most.
	check(await _come(["stranger_harve", "stranger_newt"]), "and others")
	_by_the_bar()
	var words := 0
	while _st().visit.get("phase", "") == "in" and words < 5:
		if not await _leaning():
			break
		words += 1
		player.global_position = player.clear_spot_near(_st().man(_st().h.a).global_position + Vector3(-1.6, 0, 0))
		var w := hp.trouble.word(player, "get_out")
		if w.is_empty() or w.get("answer", "") in ["mouths_stays", "escalates"]:
			_st().stopped(player)
		await physics_frames(30)
	check(words <= int(_st().d.visit.most_stops) and _st().visit.get("why", "") == "out", "a word moves them, the third at the latest (%d, %s)" % [words, _st().report()])
	check(await _gone(), "gone again")

	# One taken.
	check(await _come(["stranger_harve", "stranger_lon"]), "the last of them")
	_by_the_bar()
	check(await _till(func() -> bool: return (_st().visit.get("by", []) as Array).size() > 0, 60.0), "one of them's drunk for nothing")
	var id := StringName(String(_st().visit.by[0]))
	var man := _st().man(id)
	var tries := 0
	while _st().visit.get("phase", "") == "in" and tries < 5:
		tries += 1
		_st().take(id, player, tries > 2)
	var b := man.get_node(^"Brain") as OutlawBrain
	check(b.mood == OutlawBrain.Mood.SURRENDERED and b.arrested_by == player, "he comes, in %d (%s)" % [tries, OutlawBrain.MOOD_NAMES[b.mood]])
	check(await _till(func() -> bool: return vf.law._bound.has(man), 2.0), "the law has him in hand")
	check(vf.law.jailed(man, player) != "", "he goes in the jail")
	var e: Dictionary = vf.law.kept.values()[0] if not vf.law.kept.is_empty() else {}
	check(e.get("why", "") == "strangers" and is_equal_approx(fmod(float(e.get("until", 0.0)), 24.0), 12.0), "till noon %s" % [e])
	check(not _story(&"strangers_jailed").is_empty() and not vf.news.version_of(BarService.BARKEEP, int(_story(&"strangers_jailed").get("id", 0))).is_empty(), "the saloon knows where he went")
	check(await _gone(), "the other's gone home without him")
	_st().night.owed = {}  # (his friends' coming for him that night is test_strangers_night_valley.gd's)
	# A save in the night, and the load: he's on his bunk still, his gun gone.
	var kept := bytes_to_var(var_to_bytes(vf.law.to_dict())) as Dictionary
	man.queue_free()
	vf.law.from_dict(kept)
	check(await _till(func() -> bool: return not vf.law._cells.is_empty(), 10.0), "after a load he's in his cell again")
	man = vf.law._cells.values()[0] if not vf.law._cells.is_empty() else null
	if man == null:
		return
	b = man.get_node(^"Brain") as OutlawBrain
	await physics_frames(60)
	check(man.person_id == id and man.held_gun == null and b.mood == OutlawBrain.Mood.SURRENDERED, "himself, no gun on him, and not fighting it (%s)" % OutlawBrain.MOOD_NAMES[b.mood])
	var ref: WeakRef = weakref(man)
	man = null
	b = null
	await _at(5, 12.2)
	check(await _till(func() -> bool: return ref.get_ref() == null, 10.0), "at noon his cell's empty")
	check(vf.law.kept.is_empty() and vf.law._cells.is_empty(), "and he's off the book")

	# The night passes with them in there.
	await _at(5, 19.3)
	check(await _come(["stranger_virgil", "stranger_lon", "stranger_newt"]), "and once more")
	check(await _till(func() -> bool: return _st().h.get("lean", "") == "place" and bool(_st().h.get("up", false)), 60.0), "at it")
	var on := StringName(_st().h.w)
	check(vf.state.get(on) == &"called", "%s's held where he's leaned on" % on)
	(valley.get_node(^"DayCycle") as DayCycle).day = 6
	(valley.get_node(^"DayCycle") as DayCycle).set_time(6.5)
	hp.stand_aside("hours")
	await _none_left("the morning after")
	check(_st().visit.is_empty() and _st().had.values() == ["ran"], "it's over by morning %s" % [_st().report()])
	check(int(_story(&"strangers_ran").get("day", 0)) == 5, "and it was last night's %s" % [_story(&"strangers_ran")])
	check(vf.state.get(on) != &"called", "and %s has his day back" % on)
	check(shots == 0, "no gun went off in any of the rest")
