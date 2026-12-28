extends TestCase
## Strangers in town past the shove (#2286, StrangersGuns) in the valley, bodies and all, the visit's own clock run short:
## - your fist lands on one of them: he fights with his fists and his gun stays put up, and stood over him, they're stopped;
## - a till's robbed at a drawn gun that's on the barkeep, whose hands go up; told off, the leader goes, laughs, or turns it on you;
##   stopped before it's done, not a cent has gone, and the bottle's paid for;
## - their guns out, one lets a ball go over everybody's heads: it hits nobody, and the room minds it;
## - one of them killed: the money's back where it was, the evening's over, and the undertaker has him.

var holder: Node
var valley: ValleyWorld
var player: Player
var shots: Array = []


func before_each() -> void:
	shots = []
	Events.shot_fired.connect(_on_shot)


func after_each() -> void:
	Events.shot_fired.disconnect(_on_shot)
	ValleyFolk.murder_auto = true
	Try.set_on(&"brawl", false, false)
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
	holder = null
	player = null
	await physics_frames(3)


func _on_shot(_o: Vector3, _d: Vector3, by: Node) -> void:
	shots.append(TownNews.id_of(by))


func _till(cond: Callable, s: float) -> bool:
	for i in int(s * 60.0):
		if cond.call():
			return true
		await physics_frames(1)
	return false


func _st() -> TownStrangers:
	return valley.folk.happen.strangers


func _away() -> void:
	player.rotation.y = -PI / 2.0
	player.global_position = player.clear_spot_near(valley.folk.places.at(&"jail_e_foot") + Vector3(60, 1, 0))


func _by_the_bar() -> void:
	player.global_position = valley.folk.roster.hall_point("saloon", [6.5, 0.95, 5.6]) + Vector3.UP * 0.05


## They ride in for `order`'s leanings and no others.
func _come(ids: Array, order: Array) -> bool:
	_st().d.leans.order = order
	_st().had.clear()
	_away()
	await physics_frames(30)
	valley.folk.room.since_trouble = 100.0
	_st().come(ids)
	return await _till(func() -> bool: return _st().visit.get("phase", "") == "in", 20.0)


func _up(what: String) -> bool:
	return await _till(func() -> bool: return _st().h.get("lean", "") == what and bool(_st().h.get("up", false)), 60.0)


func _gone() -> bool:
	_away()
	return await _till(func() -> bool: return _st().visit.is_empty(), 90.0)


func _story(verb: StringName) -> Dictionary:
	var of := valley.folk.news.records.filter(func(r: Dictionary) -> bool: return r.get("happen", &"") == verb)
	return of[-1] if not of.is_empty() else {}


## What it comes to when the player goes from 2 m off to right between two men, 5 cm a step, walking `meant` or not at all.
func _edged_in(meant: Vector3) -> String:
	var a := valley.folk.folk_man(&"earl")
	var b := valley.folk.folk_man(&"drifter")
	var was: Array = [a.global_position, b.global_position, player.global_position, player._meant]
	var at := Vector3(0, 0, 0)
	a.global_position = at
	b.global_position = at + Vector3(2.0, 0, 0)
	_st().h = {"stayed": false, "gesture": HeadGesture.new(), "heat": 0.0, "w": b.person_id, "a": a.person_id}
	player._meant = meant
	var by := ""
	for i in 41:
		player.global_position = at + Vector3(1.0, 0, 2.0 - 0.05 * i)
		by = by if by != "" else _st()._answered(0.05, a, b, player)
	_st().h = {}
	a.global_position = was[0]
	b.global_position = was[1]
	player.global_position = was[2]
	player._meant = was[3]
	return by


func _cents() -> int:
	var n := 0
	for id: Variant in valley.folk.happen.money.cents:
		n += int(valley.folk.happen.money.cents[id])
	return n


func test_past_the_shove() -> void:
	StoryState.clear()
	ValleyFolk.murder_auto = false
	Try.set_on(&"brawl", true, false)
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
	var clock := valley.get_node(^"DayCycle") as DayCycle
	clock.day = 4
	clock.set_time(19.2)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(60)
	var vf := valley.folk
	var hp := vf.happen
	hp.due = []
	hp.d.quiet_s = 0.0
	_st().d.visit.merge({"drink_s": 1.0, "lean_s": 6.0, "say_s": 2.0, "gap_s": 1.0, "short_gap_s": 1.0, "ask_s": 1.0}, true)
	for id: StringName in vf.people:
		hp.money.cents[id] = hp.money.has(id)
	var town := _cents()

	# --- A fist.
	check(await _come(["stranger_harve", "stranger_lon"], ["unpaid"]), "they ride in %s" % [_st().report()])
	_by_the_bar()
	check(await _up("unpaid"), "at the barkeep")
	var man := _st().man(&"stranger_lon")
	var b := man.get_node(^"Brain") as OutlawBrain
	if not check(TryBrawlFoe.may_fight(man), "he can be fought (%s, held %s)" % [OutlawBrain.MOOD_NAMES[b.mood], b.held]):
		return
	var brawl := player.brawl as TryBrawl
	var foe := brawl.engage(man)
	check(b.fists and foe.outlaw == b, "it's the brawl's, and his brain leaves him to it")
	await physics_frames(20)
	check(_st().h.phase == "fists", "whatever they were at waits on it (%s)" % [_st().h.phase])
	check(b.mood == OutlawBrain.Mood.CALM and man.gun_holstered, "his gun's where it was")
	var stops := int(_st().visit.stops)
	brawl.end_all()
	check(not b.fists, "done, he's his own man again")
	check(await _till(func() -> bool: return int(_st().visit.get("stops", 0)) > stops, 3.0), "you're on your feet: that stopped them %s" % [_st().report()])
	check(await _gone(), "off they go")
	check(_cents() >= town, "the bottle's the house's or it isn't, and nobody's poorer (%d, %d)" % [_cents(), town])

	# --- Knocked in between two of them, a hand's breadth at a time, is no step of yours; walked there, it is.
	check(_edged_in(Vector3.ZERO) == "", "the man beaten beside him shoves him between them: he's done nothing")
	check(_edged_in(Vector3(0, 0, 1)) == "between", "on his own feet, that's a stand")

	# --- The till, stopped.
	town = _cents()
	var house := hp.money.has(BarService.BARKEEP)
	check(await _come(["stranger_harve", "stranger_newt"], ["till"]), "the next")
	_by_the_bar()
	player.global_position += Vector3(0, 0, 3.0)
	check(await _up("till"), "it's the till %s" % [_st().report()])
	var lead := _st().man(&"stranger_harve")
	var keep := vf.folk_man(BarService.BARKEEP)
	check(await _till(func() -> bool: return lead.gun_ready() and lead.pose == &"aim", 3.0), "his gun's out and up (%s)" % lead.pose)
	check(await _till(func() -> bool: return (keep.get_node(^"Brain") as CivilianBrain).mood == CivilianBrain.Mood.HANDS_UP, 3.0), "and the barkeep's hands (%s)" % [(keep.get_node(^"Brain") as CivilianBrain).mood])
	check(hp.money.has(BarService.BARKEEP) == house, "not a cent yet")
	# (Stood too near them all evening, he's still only been warned: a deputy who watches isn't shot for it.)
	(lead.get_node(^"Brain") as OutlawBrain).relations.entry(player).pressure = 9.0
	await physics_frames(20)
	check((lead.get_node(^"Brain") as OutlawBrain).mood == OutlawBrain.Mood.CALM, "sore at you, he doesn't draw on you for it")
	check(vf.room.hushed(keep.global_position), "and the room's stopped its cards")
	_st().visit.stops = 2  # (the third time: they go, whatever he thinks)
	_st().stopped(player, true)
	check(_st().visit.why == "out", "stopped, they go %s" % [_st().report()])
	check(await _till(func() -> bool: return lead.gun_holstered, 6.0), "it's put up")
	# (Sore at a deputy who stands right by him, he still goes.)
	var from := lead.global_position
	(lead.get_node(^"Brain") as OutlawBrain).relations.entry(player).pressure = 9.0
	check(await _till(func() -> bool: return lead.global_position.distance_to(from) > 1.5, 12.0), "and he's off, whoever's stood by him %s" % [_st().report()])
	check(not _story(&"strangers_gun_on").is_empty() and _story(&"strangers_till").is_empty(), "he'd a gun on him, and robbed nobody")
	check(await _gone(), "gone")
	check(hp.money.has(BarService.BARKEEP) == house and _cents() == town, "every cent's where it was (%d, %d)" % [_cents(), town])

	# --- Told off with his gun in his hand, and he won't be told.
	check(await _come(["stranger_harve", "stranger_newt"], ["till"]), "again")
	_by_the_bar()
	check(await _up("till"), "the till")
	check(_st().rough.answers("escalates", &"stranger_harve", player), "he turns it on you")
	lead = _st().man(&"stranger_harve")
	check(await _till(func() -> bool: return (lead.get_node(^"Brain") as OutlawBrain).mood == OutlawBrain.Mood.FIGHTING, 3.0), "it's a fight")
	check(await _till(func() -> bool: return _st().h.get("phase", "") == "fight", 2.0), "and the evening's turned into it")
	hp.stand_aside("hours")
	await physics_frames(3)
	check(_st().visit.is_empty() and _st().men.is_empty(), "over with the hours")

	# --- The guns out, and one of them killed with the till in his pocket.
	clock.day = 5
	clock.set_time(19.2)
	await physics_frames(60)
	for id: StringName in vf.people:
		hp.money.cents[id] = hp.money.has(id)
	town = _cents()
	house = hp.money.has(BarService.BARKEEP)
	shots = []
	_st().d.rough.shot_s = 1.0
	_st().d.rough.goes_at = 9.0  # (nobody goes for them this time)
	check(await _come(["stranger_harve", "stranger_lon"], ["till", "guns"]), "the last")
	check(await _up("guns"), "their guns are out %s" % [_st().report()])
	check(hp.money.has(BarService.BARKEEP) == 0 and house > 0, "with the till in his pocket (%d of %d)" % [hp.money.has(BarService.BARKEEP), house])
	var whole := vf.people.keys().filter(func(id: StringName) -> bool: return vf.folk_man(id) != null and vf.folk_man(id).physiology.injuries() > 0)
	check(await _till(func() -> bool: return not shots.is_empty(), 5.0), "one over their heads %s" % [_st().report()])
	check(shots.all(func(id: StringName) -> bool: return TownStrangers.is_one(id)), "it's one of them that shot %s" % [shots])
	var hurt := vf.people.keys().filter(func(id: StringName) -> bool: return vf.folk_man(id) != null and vf.folk_man(id).physiology.injuries() > 0)
	check(hurt == whole, "and it hit nobody %s" % [hurt])
	check(vf.badge.job.fines.shots.has(shots[0]) if not shots.is_empty() else false, "that's a gun fired in town")
	lead = _st().man(&"stranger_harve")
	lead.physiology._die(&"shot")
	check(await _till(func() -> bool: return _st().visit.get("phase", "") != "in", 30.0), "it's over in there %s" % [_st().report()])
	check(await _till(func() -> bool: return _st().rough.dead.has(&"stranger_harve"), 10.0), "he's dead %s" % [_st().report()])
	check(hp.money.has(BarService.BARKEEP) == house, "and the till's back (%d of %d)" % [hp.money.has(BarService.BARKEEP), house])
	check(await _gone(), "the other's gone %s" % [_st().report()])
	check(_cents() == town, "not a cent made or lost (%d, %d)" % [_cents(), town])
	check(vf.state.get(&"stranger_harve") == &"dead" and is_instance_valid(lead), "he lies where he fell")
	vf.daybook.to_undertaker(&"stranger_harve")
	await physics_frames(3)
	check(vf.gone_for_good.has(&"stranger_harve") and _st().rough.to_bury().is_empty(), "till the undertaker has him")
	check(_st().rough.living({"men": ["stranger_harve", "stranger_lon"]}).men == ["stranger_virgil", "stranger_lon"], "and it's another that leads them next time")
