extends TestCase
## Day 1's supply run (#1850; DayOne, config/day_one.json): the foreman's man comes up to you outside in
## town and asks you to the New Occidental; the store sells the month's goods on the book; the liveryman
## talks of the sheriff's horse and the sorrel, sells the hinge; the barber's bath an hour in the dark; sat
## in a chair, Z lets the day go to evening; the notebook's list struck through as it's bought; the town's
## talk isn't held for the sheriff laid on the cot.

var holder: Node
var valley: ValleyWorld
var said: Array = []
var shown: Array[String] = []


func before_each() -> void:
	Notebook.forced = true
	ValleyFolk.murder_auto = false
	StoryState.clear()
	said = []
	shown.clear()
	if not Events.spoke.is_connected(_on_spoke):
		Events.spoke.connect(_on_spoke)


func after_each() -> void:
	Notebook.forced = null
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	ValleyFolk.murder_auto = true
	StoryState.clear()
	Input.action_release(&"interact")
	Input.action_release(&"pass_time")
	var p := _player()
	if p:
		p.input_enabled = true
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _on_spoke(who: Node, text: String) -> void:
	said.append([String(who.get(&"person_id")) if who else "", text])


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## The valley on day 1 at `hour`, the sheriff brought in (`care`), the evening's cue told.
func _valley(hour: float, care := "good") -> DayOne:
	StoryState.set_fact("sheriff.morning", true, 1, 10.0)
	StoryState.set_fact("sheriff.shot", true, 1, 10.5)
	StoryState.set_fact("sheriff.care", care, 1, 12.0)
	StoryState.set_fact("cue.evening", true, 1, 12.1)
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var c := valley.get_node(^"DayCycle") as DayCycle
	c.set_time(hour)
	valley.folk._look = 0.0
	_player().wounds.shown.connect(func(text: String) -> void: shown.append(text))
	await physics_frames(10)
	var day := valley.folk.day_one
	# (A copy to quicken: the data's read once for every DayOne.)
	day.d = day.d.duplicate(true)
	day.d.answer_s = 1.5
	day.d.cps = 60.0
	day.d.gap_s = 0.2
	return day


func _put(at: Vector3, look_at := Vector3.INF) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	if look_at != Vector3.INF:
		var to := look_at - at
		p.rotation.y = atan2(-to.x, -to.z)
		p.add_look(Vector2(0.0, -p.get_pitch_degrees()))


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(3)


func _nod(p: Player) -> void:
	for k: float in [0.5, 1.0, 0.5, 0.0, -0.5, -1.0, -0.5, 0.0, 0.5, 1.0, 0.5, 0.0]:
		p.add_look(Vector2(0.0, -12.0 * k - p.get_pitch_degrees()))
		await physics_frames(3)


## A day man out in the world (called out of the book if he's in), stood still at `at`.
func _man_out(id: StringName, at: Vector3) -> HumanBody:
	var folk := valley.folk
	var man := folk.roster.call_out(id)
	if man == null:
		return null
	man.global_position = at
	var b := man.get_node_or_null(^"Brain") as CivilianBrain
	if b:
		b.go_to(at)
	await physics_frames(5)
	folk.call_over(id)  # back on his day, but where we put him (the talk calls him again)
	man.global_position = at
	if b:
		b.go_to(at)
	await physics_frames(3)
	return man


## Main Street before `place`'s door: its door point, out a few metres into the street.
func _street_by(place: StringName, out := 4.0) -> Vector3:
	var d := valley.folk.places.at(place)
	var z_mid := valley.folk.places.at(&"general_store").z * 0.0
	var at := d + Vector3(0, 0, signf(z_mid - d.z) * out if absf(z_mid - d.z) > 0.1 else out)
	return at


func test_the_foreman_s_man_comes_up_outside_and_asks_you_to_the_new_occidental() -> void:
	var day := await _valley(12.6)
	day.d.approach.invite.after_s = 0.5
	var p := _player()
	var at := valley.folk.places.at(&"doctor")
	_put(at + (valley.folk.places.at(&"hotel") - at).normalized() * 3.0, at + Vector3(0, 0, 10))
	check(await wait_until(func() -> bool: return not day.cur.is_empty(), 60 * 10), "an approach begins (%s)" % [day.report()])
	check_eq(String(day.cur.get("id", "")), "invite", "the invite first")
	check(await wait_until(func() -> bool: return StoryState.has_fact("day1.invited"), 60 * 70), "he comes up and asks (%s)" % [day.report()])
	check(await wait_until(func() -> bool: return said.any(func(x: Array) -> bool: return String(x[1]).contains("New Occidental")), 60 * 30),
			"the New Occidental, after dark (%s)" % [said])
	check(not said.any(func(x: Array) -> bool: return String(x[1]).contains("Baron") or String(x[1]).contains("foreman")), "never says who he works for")
	check(await wait_until(func() -> bool: return day.cur.is_empty() and day.leaving.is_empty(), 60 * 60), "then he goes (%s)" % [day.report()])
	check_eq(valley.folk.state.get(&"invite_man"), &"out", "out of the world, unseen")
	check(await wait_until(func() -> bool: return StoryState.has_fact("note.invited"), 60 * 3), "the notebook: somebody to meet there tonight")
	await physics_frames(60)
	check(day.cur.is_empty() or String(day.cur.id) != "invite", "once")


func test_the_store_sells_the_month_s_goods_on_the_book() -> void:
	StoryState.set_fact("day1.invited", true, 1, 12.5)
	var day := await _valley(13.5)
	var p := _player()
	var cents := p.purse.cents
	var door := valley.folk.places.at(&"general_store")
	var man := await _man_out(&"storekeeper", door + Vector3(1.5, 0, 0))
	check(man != null, "the storekeeper's out")
	_put(man.global_position + Vector3(0, 0, 1.6), man.global_position + Vector3.UP * 0.4)
	await physics_frames(20)
	check_eq(day.offer, "store", "E: the month's goods (%s)" % [day.report()])
	await _tap(&"interact")
	check_eq(String(day.cur.get("id", "")), "store", "E begins it")
	check(await wait_until(func() -> bool: return StoryState.has_fact("run.coffee"), 60 * 5), "coffee, flour, lamp oil")
	check(await wait_until(func() -> bool: return day.cur.is_empty(), 60 * 40), "he says his piece (%s)" % [day.report()])
	for k: String in ["run.coffee", "run.flour", "run.lamp_oil", "run.cartridges", "run.goods"]:
		check(StoryState.has_fact(k), k)
	check(not StoryState.has_fact("run.hinge"), "no hinge: the livery")
	check_eq(p.purse.cents, cents, "on the book: no money")
	check(said.any(func(x: Array) -> bool: return String(x[1]).contains("Hiram at the livery")), "sends you to the livery")
	check(valley.folk.state.get(&"storekeeper") != &"called", "back to his day")
	await physics_frames(30)
	check_eq(day.offer, "", "once")
	p.notebook.step()
	check(StoryState.has_fact("note.store_done"), "the notebook: a hinge, at the livery")
	var list: Array = (p.notebook.page_entries().filter(func(e: Dictionary) -> bool: return not (e.list as Array).is_empty())[0] as Dictionary).list
	check(list.filter(func(i: Dictionary) -> bool: return i.done).size() >= 4, "the list struck through (%s)" % [list])


## #1970 (ChatGPT's playtest): walked past the sheriff ("left him"), and the messenger, Hollis and Bérubé
## each said you brought him in, seconds after the loudmouth said you left him lying. Each beat's `by`
## picks the walk-away words; the rescue's keep theirs; the facts and asks are the same either way.
func test_the_town_s_words_follow_how_the_sheriff_came_in() -> void:
	var d := DayOne.load_data()
	var firsts := {"invite": (d.approach.invite.beats as Array)[0], "editor": (d.approach.editor.beats as Array)[0]}
	var hollis: Dictionary = (d.talk.store.beats as Array).filter(func(b: Dictionary) -> bool: return b.get("ask", "") == "bad")[0]
	for care: String in ["good", "poor", "left him"]:
		StoryState.set_fact("sheriff.care", care, 1, 12.0)
		var left := care == "left him"
		for who: String in firsts:
			var b := DayOne.beat_of(firsts[who])
			var credits := String(b.say).contains("brought the sheriff in")
			check(credits != left, "%s, %s: %s" % [who, care, b.say])
			check_eq(b.get("facts"), (firsts[who] as Dictionary).get("facts"), "%s, %s: the same facts" % [who, care])
		var h := DayOne.beat_of(hollis)
		check(String(h.say).begins_with("Heard you brought") != left, "Hollis, %s: %s" % [care, h.say])
		check(left == String(h.say).contains("freighter"), "Hollis, %s: the freighter's if you left him" % care)
		check_eq(h.ask, "bad", "the same ask")
		for e: Dictionary in d.approach.editor.beats:
			var eb := DayOne.beat_of(e)
			check(not (left and String(eb.say).contains("brought the sheriff in")), "Bérubé never credits you, %s: %s" % [care, eb.say])
			check_eq(eb.get("ask"), e.get("ask"), "Bérubé's asks the same")


func test_walked_past_him_hollis_sells_and_doesn_t_say_you_brought_him() -> void:
	StoryState.set_fact("day1.invited", true, 1, 12.5)
	var day := await _valley(13.5, "left him")
	var p := _player()
	var door := valley.folk.places.at(&"general_store")
	var man := await _man_out(&"storekeeper", door + Vector3(1.5, 0, 0))
	check(man != null, "the storekeeper's out")
	_put(man.global_position + Vector3(0, 0, 1.6), man.global_position + Vector3.UP * 0.4)
	await physics_frames(20)
	await _tap(&"interact")
	check_eq(String(day.cur.get("id", "")), "store", "E begins it")
	check(await wait_until(func() -> bool: return String(day.cur.get("phase", "")) == "ask" or day.cur.is_empty(), 60 * 30), "his question (%s)" % [day.report()])
	check(await wait_until(func() -> bool: return day.cur.is_empty(), 60 * 40), "his piece said (%s)" % [day.report()])
	check(said.any(func(x: Array) -> bool: return String(x[1]).contains("A freighter brought the sheriff in")), "the freighter's (%s)" % [said])
	check(not said.any(func(x: Array) -> bool: return String(x[1]).contains("Heard you brought")), "never 'you brought him'")
	for k: String in ["run.coffee", "run.flour", "run.lamp_oil", "run.cartridges", "run.goods"]:
		check(StoryState.has_fact(k), k)


## #1970: Hollis wouldn't sell while the foreman's man walked off in view (his approach held E and the
## talks till he was out of sight). The man going is his own; E at Hollis is Hollis's.
func test_hollis_sells_while_the_foreman_s_man_walks_off() -> void:
	var day := await _valley(12.6, "left him")
	day.d.approach.invite.after_s = 0.5
	var door := valley.folk.places.at(&"general_store")
	_put(_street_by(&"general_store"), _street_by(&"general_store") + Vector3(0, 0, 10))
	check(await wait_until(func() -> bool: return String(day.cur.get("id", "")) == "invite", 60 * 10), "the foreman's man comes (%s)" % [day.report()])
	check(await wait_until(func() -> bool: return not day.leaving.is_empty() or (day.cur.is_empty() and StoryState.has_fact("day1.invited")), 60 * 90), "he says his piece and goes (%s)" % [day.report()])
	check(StoryState.has_fact("day1.invited"), "invited (%s)" % [day.report()])
	var words: Array = day.log.filter(func(l: Array) -> bool: return l.size() > 3 and l[2] == "said").map(func(l: Array) -> String: return String(l[3]))
	check(words.any(func(w: String) -> bool: return w.contains("East Road this morning")), "walked past him: the East Road, not 'brought him in' (%s)" % [words])
	check(not words.any(func(w: String) -> bool: return w.contains("brought the sheriff in")), "never credited")
	check(not day.leaving.is_empty(), "still walking off (%s)" % [day.report()])
	check(day.cur.is_empty(), "his going isn't a talk")
	var man := await _man_out(&"storekeeper", door + Vector3(1.5, 0, 0))
	check(man != null, "the storekeeper's out")
	if man == null:
		return
	_put(man.global_position + Vector3(0, 0, 1.6), man.global_position + Vector3.UP * 0.4)
	await physics_frames(20)
	var going := not day.leaving.is_empty()
	print("    the man still going at the tap: %s" % going)
	check_eq(day.offer, "store", "Hollis's on offer (the man still going: %s) (%s)" % [going, day.report()])
	await _tap(&"interact")
	check_eq(String(day.cur.get("id", "")), "store", "E at Hollis begins his (%s)" % [day.report()])
	check(await wait_until(func() -> bool: return day.leaving.is_empty(), 60 * 60), "the man's gone in time (%s)" % [day.report()])


func test_the_liveryman_the_horse_s_feed_the_sorrel_and_the_hinge() -> void:
	var day := await _valley(13.5)
	var p := _player()
	p.purse.cents = 200
	var man := await _man_out(&"liveryman", valley.folk.places.at(&"livery"))
	check(man != null, "the liveryman's out")
	_put(man.global_position + Vector3(1.6, 0, 0), man.global_position + Vector3.UP * 0.4)
	await physics_frames(20)
	check_eq(day.offer, "livery", "E: talk to him (%s)" % [day.report()])
	await _tap(&"interact")
	check(await wait_until(func() -> bool: return String(day.cur.get("phase", "")) == "ask", 60 * 10), "who pays his feed? (%s)" % [day.report()])
	await _nod(p)
	check(await wait_until(func() -> bool: return day.cur.is_empty(), 60 * 40), "his piece said (%s)" % [day.report()])
	check_eq(StoryState.get_fact("day1.feed"), "harlan", "you pay the sheriff's horse's feed")
	check(StoryState.has_fact("day1.sorrel"), "the bald-faced sorrel off the East Road")
	check(StoryState.has_fact("run.hinge"), "the hinge")
	check_eq(p.purse.cents, 200 - 50 - 10, "fifty cents the week, a dime the hinge")


func test_e_by_the_tied_horse_facing_hiram_is_his_talk_only() -> void:
	# (#1944: one E opened the ride's list and his talk at once.)
	var day := await _valley(13.5)
	var ride := valley.ride
	check(ride != null and ride.horse != null, "your horse")
	if ride == null or ride.horse == null:
		return
	ride.stand_horse(&"town")
	var p := _player()
	var stand: Vector3 = ride.spots[&"town"].stand
	var horse_at := ride.horse.global_position
	# Hiram by his shoulder, you facing them both.
	var side := (horse_at - stand)
	side.y = 0.0
	var man := await _man_out(&"liveryman", stand + side.normalized() * 1.6 + side.normalized().cross(Vector3.UP) * 0.8)
	check(man != null, "the liveryman's out")
	_put(stand, man.global_position + Vector3.UP * 0.4)
	await physics_frames(20)
	check(ride.horse_here() != null, "the horse by you")
	check_eq(day.offer, "livery", "E: talk to him (%s)" % [day.report()])
	check(not ride.claims_use(p), "the horse doesn't claim E while he's there to talk")
	check(not shown.has("E: ride somewhere"), "nor says so (%s)" % [shown])
	await _tap(&"interact")
	await physics_frames(5)
	check_eq(String(day.cur.get("id", "")), "livery", "E is his talk")
	check_eq(ride.state, &"idle", "and not the ride's list")
	check(await wait_until(func() -> bool: return day.cur.is_empty() or String(day.cur.get("phase", "")) == "ask", 60 * 10), "his talk goes on")
	check_eq(ride.state, &"idle", "the list never came up")


func test_earl_s_record_says_where_he_died() -> void:
	# (#1944: he died in Doc's front room; the morning's record said "on the way".)
	var md: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://config/valley_folk.json")) as Dictionary).get("morning", {})
	var room := FolkDayBook.earl_death_text(md, "doctor", "front_room")
	check(room.contains("front room") and not room.contains("on the way"), "died in the front room: %s" % room)
	check(FolkDayBook.earl_death_text(md, "doctor", "street").contains("on the way"), "died in the street: on the way")
	var door := FolkDayBook.earl_death_text(md, "doctor", "door")
	check(door.contains("doctor's step") and not door.contains("on the way"), "died at the door: on the doctor's step (#1970, Sean): %s" % door)
	check(FolkDayBook.earl_death_text(md, "", "street").contains("on the way"), "died in the street, let go of there (#1944's replay): on the way, not 'through the head'")
	check(not FolkDayBook.earl_death_text(md, "", "yard").contains("doctor"), "died in the yard: never the doctor's")
	for w: String in ["front_room", "street", "door", "yard", ""]:
		check(FolkDayBook.earl_death_text(md, "doctor" if w != "yard" else "", w).contains("Cody"), "%s: names Cody" % w)


func test_the_barber_s_bath_an_hour_heard_through_the_partition() -> void:
	var day := await _valley(14.0)
	var p := _player()
	p.purse.cents = 100
	var pt := day.door_point("barber")
	check(pt != Vector3.INF, "the barber's door")
	var c := valley.get_node(^"DayCycle") as DayCycle
	_put(pt + Vector3(0, 0, 1.0 if pt.z < 0.0 else -1.0), pt + Vector3.UP * 1.2)
	await physics_frames(10)
	check(not p.knock.door_here().is_empty(), "a door to knock at (%s)" % [p.knock.report()])
	await _tap(&"interact")
	check_eq(String(day.cur.get("kind", "")), "door", "the knock's answered")
	check(await wait_until(func() -> bool: return String(day.cur.get("phase", "")) == "ask", 60 * 10), "thirty-five for both")
	var before := c.time_of_day
	await _nod(p)
	check(await wait_until(func() -> bool: return StoryState.has_fact("run.bath"), 60 * 30), "bathed and shaved (%s)" % [day.report()])
	check_eq(p.purse.cents, 65, "thirty-five cents")
	check(absf(fposmod(c.time_of_day - before, 24.0) - 1.0) < 0.1, "an hour gone (%s to %s)" % [before, c.time_of_day])
	check(p.sleep.last_line == "" and day.log.any(func(x: Array) -> bool: return x[2] == "bathed"), "the talk heard, then the light")
	check(p.input_enabled, "your hands back")


func test_sat_in_a_chair_z_lets_the_day_go_to_evening() -> void:
	await _valley(15.0)
	var p := _player()
	var chair := Seating.free_chair_near(get_tree(), valley.folk.roster.spot_point(valley.folk.roster.spot("store_bench"))[0] + Vector3.UP * 0.47, 4.0)
	check(chair != null, "a chair by the store")
	check(p.seat.sit(chair), "sat")
	await physics_frames(5)
	await _tap(&"pass_time")
	var c := valley.get_node(^"DayCycle") as DayCycle
	check(await wait_until(func() -> bool: return not p.sleep.sleeping and c.time_of_day > 19.0, 60 * 10), "evening (%s)" % c.get_clock_text())
	check(absf(c.time_of_day - PlayerSleep.EVENING_H) < 0.05, "half past seven")
	check(p.seat.seated(), "still sat")
	await _tap(&"pass_time")
	await physics_frames(5)
	check(not p.sleep.sleeping and absf(c.time_of_day - PlayerSleep.EVENING_H) < 0.05, "not past the evening (%s)" % p.sleep.refused)


## The foreman's man still on his way up to you (#1879), E at Hiram is Hiram's talk; the man's put off, not lost.
func test_e_at_hiram_while_the_foreman_s_man_is_coming() -> void:
	var day := await _valley(13.5)
	var man := await _man_out(&"liveryman", valley.folk.places.at(&"livery"))
	_put(man.global_position + Vector3(1.6, 0, 0), man.global_position + Vector3.UP * 0.4)
	check(await wait_until(func() -> bool: return day.start_approach("invite", _player()) or not day.cur.is_empty(), 60 * 5), "he sets out")
	day.cur.man.global_position += (day.cur.man.global_position - man.global_position).normalized() * 12.0  # (a way to come yet)
	await physics_frames(20)
	check(day.coming(), "on his way (%s)" % [day.report()])
	check_eq(day.offer, "livery", "Hiram's on offer all the same")
	check(day.talk_offered(_player()), "before the horse's list")
	await _tap(&"interact")
	check_eq(String(day.cur.get("id", "")), "livery", "E is his talk (%s)" % [day.report()])
	check(day.offered(day.d.approach.invite), "the invitation's still to come")


## A talk after a knock (#1879): the 45 s he answers his door for don't end it, a talk you walked off from goes on
## where it stopped (the hinge was lost for good), and one whose man is freed never stops the rest of the day's.
func test_a_talk_outlasts_the_knock_goes_on_where_it_stopped_and_never_sticks() -> void:
	var day := await _valley(14.0)
	var folk := valley.folk
	var p := _player()
	var at := _street_by(&"general_store", 6.0)
	var man := await _man_out(&"storekeeper", at)
	check(man != null, "Hollis out")
	folk.roster.call_out(&"storekeeper")
	folk.answering[&"storekeeper"] = {"shop": &"general_store", "by": p, "t": 44.9, "said": true, "said_t": 0.0, "again": true}
	_put(at + Vector3(0, 0, 1.8), at)
	check(day.start_talk("store", p), "the talk begins")
	await physics_frames(60)
	check_eq(String(folk.state.get(&"storekeeper")), "called", "his knock's time up, he's still yours")
	check(StoryState.has_fact("run.goods"), "the goods")
	_put(at + Vector3(0, 0, 14.0), at)
	check(await wait_until(func() -> bool: return day.cur.is_empty(), 60 * 3), "walked off: it ends")
	check(day.talk_on("store"), "still to be had")
	var k := int(day._left.get("store", 0))
	check(k > 0, "from where it stopped (%d)" % k)
	man = await _man_out(&"storekeeper", at)
	_put(at + Vector3(0, 0, 1.8), at)
	check(day.start_talk("store", p) and int(day.cur.i) == k, "on from there (%s)" % [day.cur.get("i")])
	var stand_in := HumanBody.new()
	day.cur.man = stand_in
	stand_in.free()
	await physics_frames(3)
	check(day.cur.is_empty(), "a freed man's talk is let go")
	check(day.talk_on("store"), "and can be had again")


## Z never sits Harlan through the story (#1879): on the burying's morning it stops with time to walk up, and
## says so; the day after, at Doc's hour; on the morning the sheriff's sinking, when Doc's runner sets out.
func test_z_stops_in_time_for_the_burying_and_for_doc() -> void:
	await _valley(15.0)
	var p := _player()
	var c := valley.get_node(^"DayCycle") as DayCycle
	var book := valley.folk.daybook
	StoryState.set_fact("nolaw.murder", "done", 1, 22.0)
	ValleyFolk.murder_auto = true
	check_near(float(book.wait_stop(2, 6.0, 13.5).get("ahead", -1.0)), 1.5, 0.01, "day 2: till Doc sends for him")
	StoryState.set_fact("nolaw.sheriff", "dead", 2, 9.0)
	check(book.wait_stop(2, 12.0, 7.5).is_empty(), "the day he died: till evening")
	ValleyFolk.murder_auto = false
	var chair := Seating.free_chair_near(get_tree(), valley.folk.roster.spot_point(valley.folk.roster.spot("store_bench"))[0] + Vector3.UP * 0.47, 4.0)
	c.pass_hours(48.0 + 6.0 - c.time_of_day)
	check_eq(c.day, 3, "day 3")
	check(p.seat.sit(chair), "sat")
	shown.clear()
	ValleyFolk.murder_auto = true
	check(await wait_until(func() -> bool: return shown.any(func(x: String) -> bool: return x.begins_with("Z:")), 60 * 10), "Z's said")
	check(shown.any(func(x: String) -> bool: return x.contains("burying")), "till the burying, not evening (%s)" % [shown])
	await _tap(&"pass_time")
	check(await wait_until(func() -> bool: return not p.sleep.sleeping and c.time_of_day > 9.0, 60 * 10), "passed (%s)" % c.get_clock_text())
	check(c.day == 3 and c.time_of_day < 9.4, "time to walk up for ten (%s)" % c.get_clock_text())
	ValleyFolk.murder_auto = false
	StoryState.set_fact("nolaw.funeral", "attended", 3, 10.5)
	StoryState.set_fact("nolaw.doc_word", "yes", 3, 10.5)
	ValleyFolk.murder_auto = true
	check(book.wait_stop(3, 12.0, 7.5).is_empty(), "after it, that day's his own")
	check_near(float(book.wait_stop(4, 6.0, 13.5).get("ahead", -1.0)), 4.5, 0.01, "day 4: till Doc's man")
	ValleyFolk.murder_auto = false


func test_the_town_talks_with_the_sheriff_on_the_cot() -> void:
	await _valley(13.0)
	var folk := valley.folk
	folk.state[&"dying_sheriff"] = &"act"
	folk.taken_in["dying_sheriff"] = {"at": Vector3.ZERO, "t": 0}
	check(not folk._story_on(), "the sheriff laid on the cot doesn't hold the town's talk")
	folk.taken_in.erase("dying_sheriff")
	check(folk._story_on(), "a scene's man does")
	folk.state[&"dying_sheriff"] = &"out"
