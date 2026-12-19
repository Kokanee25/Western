extends TestCase
## The dead stay dead (#1747; BodyStages for everyone, Burial, config/body_stages.json `burial`): a
## townsman killed in the street at noon lies there at 3 pm, is at the undertaker's by night, in his
## coffin the next day, and buried the day after at his own burial, with mourners from his card, a marker
## with his name and dates, what he's buried with in the save, the box in the ground for a dig to find,
## and the town speaking of him.

var holder: Node
var valley: ValleyWorld


func before_each() -> void:
	ValleyFolk.murder_auto = false  # (No Law's story has its own tests: here only the town's dead)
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


func _at(day: int, h: float, frames := 10) -> void:
	_clock().day = day
	_clock().set_time(h)
	await physics_frames(1)
	valley.folk._look = 0.0
	valley.folk.stages._look = 0.0
	await physics_frames(frames)


func _put(at: Vector3, toward := Vector3.INF) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	if toward != Vector3.INF:
		p.rotation.y = atan2(-(toward.x - at.x), -(toward.z - at.z))


## Off out of town on the east road, looking away from it (nothing in town or on the hill in your view).
func _away() -> void:
	_put(Vector3(260.0, valley.folk.ground(260.0, 40.0), 40.0), Vector3(500.0, 0.0, 40.0))


func _kill(id: StringName) -> HumanBody:
	var f := valley.folk
	var man := f.folk_man(id)
	if man == null:
		return null
	man.physiology._die(&"shot")
	await physics_frames(30)
	if f.news:
		f.news.found(&"loudmouth", id, true, man.global_position)  # (the town knows he's down)
	return man


func test_a_townsman_killed_at_noon_is_kept_coffined_and_buried() -> void:
	var f := valley.folk
	var id := &"townsman"
	await _at(2, 12.0, 60 * 3)
	var man := f.folk_man(id)
	check(man != null and f.state.get(id) == &"in", "Mr. Peck out on the walks at noon (%s)" % [f.state.get(id)])
	if man == null:
		return
	var at := man.global_position
	man = await _kill(id)
	check_eq(String(f.state.get(id)), "dead", "he's dead in the folk's book")
	# 3 pm: still where he fell (about half a day before he's taken: dead.seen_h).
	_away()
	await _at(2, 15.0, 60 * 2)
	check(not f.gone_for_good.has(id), "not taken by 3 pm")
	check(is_instance_valid(man) and FolkDayBook._body_at(man).distance_to(at) < 3.0, "his body where he fell at 3 pm")
	# By night: the undertaker's been for him, out of your sight.
	f.data["dead"]["walk_at_most_s"] = 3.0
	await _at(2, 21.0, 60 * 8)
	check(f.gone_for_good.has(id), "taken to the undertaker's by night (%s)" % [f.dead_out.get(id)])
	check(BodyStages.stage_of(String(id)) in ["in", "cellar", "dressed"], "at the stages (%s)" % BodyStages.stage_of(String(id)))
	check(f.stages.bodies.has(String(id)), "his body kept at the shop, not freed")
	check(StoryState.has_fact("burial_due.townsman"), "his burial's day set")
	check_eq(int(StoryState.get_fact("burial_due.townsman", 0)), 4, "buried two days on")
	# (#1991) One who neither saw him nor was told says nothing of him that night; by the next day the town knows.
	if f.news:
		f.news.versions.erase(&"barber")
		check(f.stages.knows(&"loudmouth", "townsman"), "the man who found him knows")
		check(not f.stages.knows(&"barber", "townsman"), "the barber, not told, doesn't know yet")
		check(f.stages.mention(&"barber").is_empty(), "so he doesn't speak of him")
	# The next evening: in his coffin, in the window (nobody else in it).
	await _at(3, 18.5, 60 * 2)
	check_eq(BodyStages.stage_of("townsman"), "window", "in his coffin in the window the next evening")
	check(CoffinStock.coffin_of("townsman") != "", "a coffin from the stock (%s)" % CoffinStock.coffin_of("townsman"))
	# Two townsfolk speak of him.
	var said: Array = []
	for pid: StringName in [&"loudmouth", &"barber", &"storekeeper"]:
		var l := f.stages.mention(pid)
		if not l.is_empty():
			said.append([pid, l[1]])
	print("  mentions: %s" % [said])
	check(said.size() >= 2, "two townsfolk mention him (%s)" % [said])
	check(said.any(func(x: Array) -> bool: return "Peck" in String(x[1])), "by name")
	check(f.stages.mention(&"loudmouth").is_empty(), "each once")
	# The day after: his burial, from 14:00 (its mourners set out) to the grave filled once you're off the hill.
	f.stages.burial_pace = 0.08
	await _at(4, 14.2, 60 * 2)
	var b := f.burial as Burial
	check(b != null, "his burial begun")
	if b == null:
		return
	var names: Array = (b.data.mourners as Array).map(func(m: Dictionary) -> String: return String(m.id))
	print("  mourners: %s" % [names])
	check("churchman" in names, "the preacher")
	check("loudmouth" in names, "Mapes, his friend (his card)")
	check(names.size() >= 4, "his own (%s)" % [names])
	await physics_frames(60 * 3)
	# (#1994) The undertaker bears his own burials' box with his help: both gathered, both on it.
	var bearers: Array = b.data.get("bearers", [])
	check(b.men.has(&"undertaker"), "the undertaker came (%s; %s)" % [b.men.keys(), f.state.get(&"undertaker")])
	check(bearers.size() == 2 and b.men.has(StringName(bearers[1])), "and his help, %s" % [bearers])
	check(b.carry != null and b.carry.lead != null and b.carry.lead.person_id == &"undertaker", "he leads the box")
	_clock().set_time(15.02)  # (its hour: the gathered mourners' service begins)
	var n := 0
	while n < 60 * 150 and BodyStages.stage_of("townsman") != "buried":
		await physics_frames(60)
		n += 60
		if n % (60 * 20) == 0:
			f.stages._look = 0.0
	print("  burial: %s" % [b.timeline.slice(-12)])
	check_eq(BodyStages.stage_of("townsman"), "buried", "buried")
	check(b.carry != null and b.carry.borne, "the box fetched and carried by its bearers, not set down by nobody")
	check(StoryState.has_fact("burial.townsman"), "the burial's told (%s)" % [StoryState.get_fact("burial.townsman")])
	await physics_frames(60)
	var g := BodyStages.grave("townsman")
	print("  grave: %s" % [g])
	check_eq(String(g.get("name", "")), "Lyman Peck", "his name on the grave's record")
	check_eq(int(g.get("born", 0)), 1839, "born")
	check((g.get("with", []) as Array).size() >= 2, "what he's buried with, from his card")
	check((g.get("mourners", []) as Array).has("loudmouth"), "who came, kept")
	check(StoryState.to_dict().facts.has("grave.townsman"), "in the save's story")
	var mk := f.stages.marker("townsman")
	check(mk != null, "a marker on his grave")
	var words := f.stages.mound("townsman").get_node_or_null(^"Words") as Label3D if f.stages.mound("townsman") else null
	check(words != null and "LYMAN PECK" in words.text and "1839" in words.text and "1882" in words.text, "his name and dates on it (%s)" % [words.text if words else ""])
	check(CoffinStock.is_out(CoffinStock.coffin_of("townsman")), "his coffin out of the shop for good")
	# The grave remembers: the box in the ground, found by a dig.
	var ground := Ground.of(get_tree())
	check(ground != null and ground.buried.has(&"grave_townsman"), "the box in the ground")
	if ground != null and ground.buried.has(&"grave_townsman"):
		var box_at: Vector3 = ground.buried[&"grave_townsman"]
		Events.ground_uncovered.emit(&"grave_townsman", box_at)
		await physics_frames(5)
		check(bool(BodyStages.grave("townsman").get("dug", false)), "dug up: kept")
		check(f.get_parent().get_node_or_null(^"Box_townsman") != null, "the box found in the hole")


## Two dead at once: one window (the second waits in his coffin where it stands); a stranger's burial has the
## shared card's lines (nobody knew him); coffins past the showroom's stock are made up.
func test_two_dead_one_window_and_nobody_knew_him() -> void:
	var f := valley.folk
	_away()
	await _at(2, 12.0, 60)
	for id: StringName in [&"townsman", &"drifter"]:
		if f.folk_man(id) == null:
			continue
		await _kill(id)
	f.data["dead"]["walk_at_most_s"] = 3.0
	await _at(2, 22.0, 60 * 8)
	var dead := BodyStages.dead_ids()
	print("  taken: %s" % [dead])
	check(dead.size() >= 2, "both taken in (%s)" % [dead])
	await _at(3, 19.0, 60 * 2)
	var in_window := dead.filter(func(d: String) -> bool: return BodyStages.stage_of(d) == "window")
	check_eq(in_window.size(), 1, "one in the window (%s)" % [dead.map(func(d: String) -> String: return BodyStages.stage_of(d))])
	for d: String in dead:
		check(CoffinStock.coffin_of(d) != "", "%s has a coffin" % d)
	# More dead than the showroom holds: made up off his rack.
	StoryState.set_fact("coffin.ghost_a", "display_1_coffin", 3, 19.0)
	StoryState.set_fact("coffin.ghost_b", "display_2_coffin", 3, 19.0)
	StoryState.set_fact("coffin.ghost_c", "carcass", 3, 19.0)
	var made := CoffinStock.claim("ghost_d", 3, 19.0)
	check_eq(made, "made_ghost_d", "a coffin made up once the stock's gone")
	var shop := CoffinStock.shop(get_tree())
	var mp := CoffinStock.prop(shop, made)
	check(mp != null and mp.is_inside_tree(), "stood out in the shop")
	# A stranger's burial: the shared card's lines, by those here.
	var bu := Moment.start_named(&"burial", f.get_parent() as Node3D, null, {"dead": "cowboy", "wait_hour": true}) as Burial
	check(bu != null, "a burial for a stranger")
	if bu != null:
		var keys: Array = (bu.data.speakers as Dictionary).keys().filter(func(k: String) -> bool: return k.begins_with("card_"))
		var texts: Array = keys.map(func(k: String) -> String: return String(((bu.data.lines as Dictionary)[k] as Dictionary).any[0]))
		print("  stranger's lines: %s" % [texts])
		check(texts.any(func(t: String) -> bool: return "no name" in t or "stranger" in t or "If any man here knew him" in t), "nobody knew him (%s)" % [texts])
		bu.reset()


## The blind playtest (#1994): on the burial's day the undertaker was held `called` in his shop (his stage
## work) and never came; nobody carried the box. The burial calls him off it: he and his help bear it.
func test_the_undertaker_called_away_still_bears_the_box() -> void:
	var f := valley.folk
	await _at(2, 12.0, 60 * 3)
	if f.folk_man(&"townsman") == null:
		check(false, "Mr. Peck out at noon")
		return
	await _kill(&"townsman")
	_away()
	f.data["dead"]["walk_at_most_s"] = 3.0
	await _at(2, 21.0, 60 * 8)
	check(f.gone_for_good.has(&"townsman"), "taken in by night")
	f.stages.burial_pace = 0.08
	await _at(4, 13.5, 60)
	f.roster.call_out(&"undertaker", true)  # (held at the shop, as the playtest found him)
	check_eq(String(f.state.get(&"undertaker")), "called", "he's called")
	await _at(4, 14.2, 60 * 3)
	var b := f.burial as Burial
	check(b != null, "his burial begun")
	if b == null:
		return
	check(b.men.has(&"undertaker"), "the undertaker came (%s; %s)" % [b.men.keys(), f.state.get(&"undertaker")])
	_clock().set_time(15.02)
	var n := 0
	while n < 60 * 150 and BodyStages.stage_of("townsman") != "buried":
		await physics_frames(60)
		n += 60
	check_eq(BodyStages.stage_of("townsman"), "buried", "buried")
	check(b.carry != null and b.carry.borne, "the box borne by its bearers")


## The blind playtest (#2003): a day and a half after the killing nobody on the street named him, though
## `mention` worked in the test. Walk past the townsfolk the next morning: one says his line, by name.
func test_a_man_you_pass_the_day_after_speaks_of_him() -> void:
	var f := valley.folk
	await _at(2, 12.0, 60 * 3)
	if f.folk_man(&"townsman") == null:
		check(false, "Mr. Peck out at noon")
		return
	await _kill(&"townsman")
	_away()
	f.data["dead"]["walk_at_most_s"] = 3.0
	await _at(2, 21.0, 60 * 8)
	check(f.gone_for_good.has(&"townsman"), "taken in by night")
	await _at(3, 10.5, 60 * 2)
	var heard := []
	var tried := []
	for pd: Dictionary in f.data.people:
		var id := StringName(pd.id)
		if not pd.has("day") or pd.has("act") or f.state.get(id) != &"in":
			continue
		var man := f.folk_man(id)
		if man == null or not man.physiology.is_conscious():
			continue
		tried.append(id)
		var n0: int = f.heard.size()
		for i in 25:  # (about 40 s by him: his first word, then his gap)
			_put(man.global_position + Vector3(1.6, 0.0, 0.0), man.global_position)
			await physics_frames(100)
		for h: Array in f.heard.slice(n0):
			if String(h[1]).begins_with("dead.townsman") or (String(h[1]).begins_with("news.") and ("Peck" in String(h[2]) or "townsman" in String(h[2]))):
				heard.append(h)
		if heard.any(func(h: Array) -> bool: return String(h[1]).begins_with("dead.")):
			break
	print("  tried %s; heard %s" % [tried, heard])
	check(heard.any(func(h: Array) -> bool: return String(h[1]).begins_with("dead.townsman")), "a man you pass speaks of him the day after (%s)" % [heard])
	check(not heard.is_empty() and heard.all(func(h: Array) -> bool: return "Peck" in String(h[2]) and not "townsman" in String(h[2])), "by name, never 'the townsman'")
	# The undertaker's word over him has his name too (his bark's {whom}: "Mr. Peck. Shot. ...").
	check_eq(String((f.news_of_down(&"loudmouth", &"townsman").get("slots", {}) as Dictionary).get("whom", "")), "Mr. Peck", "the man down named as the town calls him")


## The blind playtest (#2003): three mourners walking down from a burial stood pressed to the cemetery's
## south fence (z -186.2) for two minutes: the lane's foot was 8 m east of the gate. A man at the graves
## sent home walks out through the gate and off the hill.
func test_mourners_leave_the_yard_by_its_gate() -> void:
	var f := valley.folk
	await _at(2, 10.0, 60)
	var bu := Moment.start_named(&"burial", f.get_parent() as Node3D, null, {"dead": "cowboy", "wait_hour": true}) as Burial
	check(bu != null, "a burial: the lane in the folk's places")
	var yard := get_tree().root.find_child("Cemetery", true, false) as Cemetery
	check(yard != null and f.places.has(&"funeral_gate_in"), "the gate on the lane")
	if bu == null or yard == null:
		return
	var gate_x := yard.global_position.x + float(yard.cfg.gate.centre)
	var fence_z := yard.global_position.z + float(yard.cfg.half[1])
	var out: Array = []
	for id: StringName in [&"liveryman", &"storekeeper", &"landlady"]:
		var man := f.folk_man(id)
		var b := man.get_node_or_null(^"Brain") as CivilianBrain if man else null
		if b == null:
			continue
		var post := b.post
		# At the graves, a stride apart, then home as the burial sends its day folk (Funeral._leave).
		var at := Vector3(gate_x + 6.0 + out.size() * 1.2, 0.0, fence_z - 9.0)
		at.y = f.ground(at.x, at.z) + 0.05
		man.global_position = at
		b.go_to(post)
		out.append([id, man])
	_away()
	var crossed := {}
	for s in 90:
		await physics_frames(60)
		for e: Array in out:
			var m: HumanBody = e[1]
			if not crossed.has(e[0]) and m.global_position.z > fence_z + 0.5:
				crossed[e[0]] = [snappedf(m.global_position.x, 0.1), s]
	print("  out of the yard: %s (gate x %.1f)" % [crossed, gate_x])
	check_eq(crossed.size(), out.size(), "all out of the yard within 90 s (%s)" % [crossed])
	for k: StringName in crossed:
		check(absf(float(crossed[k][0]) - gate_x) < 2.5, "%s out by the gate (x %s)" % [k, crossed[k][0]])
	bu.reset()
