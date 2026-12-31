extends TestCase
## Main Street's quirks (#2154) in the valley itself: each thing stands where the plan has it, does what its rule
## says there, and the people by it say so, through the speech gate, only while it's true. (The parts alone:
## test_quirks.gd.)

var holder: Node
var valley: ValleyWorld
var folk: ValleyFolk
var q: TownQuirks


## The valley built once for the file: each test sets its own day and hour.
func before_each() -> void:
	ValleyFolk.murder_auto = false
	StoryState.clear()
	if holder != null:
		return
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	folk = valley.folk
	q = folk.quirks


func after_each() -> void:
	ValleyFolk.murder_auto = true
	StoryState.clear()


## `who`: {id: [spot, do]}, each there all day, everybody else as the book has them.
func _day(day: int, hour: float, who: Dictionary) -> void:
	for id: StringName in who:
		var p := folk._person(id)
		p["day"] = [{"from": 0.0, "at": who[id][0], "do": who[id][1]}]
		folk._legs.erase(id)
	var c := valley.get_node(^"DayCycle") as DayCycle
	c.day = day
	c.set_time(hour)
	await physics_frames(1)
	folk._look = 0.0
	await physics_frames(60 * 5)


func _you(at: Vector3, look: Vector3) -> Player:
	var p := q.player()
	p.global_position = at
	p.velocity = Vector3.ZERO
	await physics_frames(2)
	var cam := p.get_viewport().get_camera_3d()
	var to := look - cam.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	await physics_frames(1)
	cam = p.get_viewport().get_camera_3d()
	to = look - cam.global_position
	_pitch(p, atan2(to.y, Vector2(to.x, to.z).length()))
	await physics_frames(3)
	return p


func _pitch(p: Player, a: float) -> void:
	p.add_look(Vector2(0.0, rad_to_deg(a) - p.get_pitch_degrees()), false)


func _logged(on: String) -> Array:
	return q.log.filter(func(l: Array) -> bool: return l[0] == on)


## What was said aloud (Events.spoke), as [who, text].
var spoke: Array = []


func _hear(on: bool) -> void:
	spoke.clear()
	if on and not Events.spoke.is_connected(_heard):
		Events.spoke.connect(_heard)
	elif not on and Events.spoke.is_connected(_heard):
		Events.spoke.disconnect(_heard)


func _heard(who: Node, text: String) -> void:
	spoke.append([String((who as HumanBody).person_id) if who is HumanBody else "", text])


func _said(text: String) -> bool:
	return spoke.any(func(s: Array) -> bool: return String(s[1]) == text)


func test_the_five_stand_where_the_plan_has_them() -> void:
	q.find()
	check(q.barrel != null and q.barrel.contents.open and q.holds("barrel_low") or Calendar.weekday(folk.town_day()) == 1, "the bakery's fire barrel, half full")
	check(q.bench != null and q.bench.places.size() == 3, "the bench before the jail")
	check(q.coffin != null and q.holds("coffin_out"), "the coffin out on its trestles")
	check(q.rail != null and q.rail.rot.has("post0") and q.rail.stands(), "the New Occidental's rail with a rotten post")
	if q.rail != null:
		check(q.rail.to_global(Vector3.ZERO).x < q.rail.to_global(Vector3(q.rail.length, 0, 0)).x, "its west one")
		check(street_horses_at_rail() >= 2, "horses tied at it (%d)" % street_horses_at_rail())
	check(q.street().summary().skipped.is_empty(), "nothing of the street's left out for it (%s)" % [q.street().summary().skipped])


func street_horses_at_rail() -> int:
	return q.street().horses.filter(func(h: Horse) -> bool: return TownQuirks._tied_to(h, q.rail)).size()


func test_the_barrel_he_filled_on_monday() -> void:
	q.find()
	await _you(q.barrel.global_position + Vector3(6, 0.1, 6), q.barrel.global_position)
	_hear(true)
	await _day(5, 9.0, {&"baker": ["bakery_walk", "stand"], &"townsman": ["barrel_look", "peer"]})
	check(folk.state.get(&"baker") == &"in" and folk.state.get(&"townsman") == &"in", "the baker's out, and a man's at the barrel (%s, %s)" % [folk.state.get(&"baker"), folk.state.get(&"townsman")])
	var man := folk.folk_man(&"townsman")
	await wait_until(func() -> bool: return _said("Which Monday?"), 60 * 25)
	check(TownQuirks.chore_of(man) != null and TownQuirks.chore_of(man).kind == &"peer", "he looks in it")
	check(_said("Full to the brim. I filled it Monday."), "the baker says it's full (%s)" % [spoke])
	check(_said("Which Monday?"), "and he's asked which Monday (%s; %s; refused %s)" % [spoke, q.log, Speech.refused.slice(-4)])
	check(q.barrel.contents.litres < q.barrel.contents.capacity * 0.55, "it isn't")
	# Full, there's nothing to say: the line's true or it isn't said.
	q.fill_barrel()
	check(not q.holds("barrel_low"), "filled, he'd be right")
	q._said.clear()
	q.log.clear()
	await physics_frames(60 * 6)
	check(_logged("quirk.barrel").is_empty(), "and nobody brings it up")
	q.barrel.contents.set_litres(q.barrel.contents.capacity * 0.5, "dust")
	q.filled_day = -1
	# You over it.
	var b := q.barrel.global_position
	folk._person(&"townsman")["day"] = [{"from": 0.0, "in": "hotel", "do": "home"}]
	var p := await _you(Vector3(b.x, b.y + 0.1, b.z + 0.85), b + Vector3.UP * 0.45)
	check(q.looking_in(p), "you, stood over it looking down, are looking in it")
	_pitch(p, 0.0)
	await physics_frames(2)
	check(not q.looking_in(p), "and looking over it, not")
	_hear(false)


func test_sarge_s_bench() -> void:
	await _day(5, 12.5, {&"town_drunk": ["jail_bench_e", "doze"]})
	var sarge := folk.folk_man(&"town_drunk")
	check(sarge != null, "Sarge is out")
	if sarge == null:
		return
	await wait_until(func() -> bool: return sarge.has_meta(&"asleep"), 60 * 20)
	var on := q._sarge_place()
	check(on != null and on.place_id == &"east", "he's on the bench's east end (%s, %s)" % [sarge.pose, folk.state.get(&"town_drunk")])
	check(sarge.has_meta(&"asleep"), "asleep")
	check(Speech.say(sarge, "Nobody hears this.", {"tier": Speech.Tier.AMBIENT}) == false, "and he says nothing asleep")
	check(q.holds("sarge_on_bench") and not q.bench.loose, "it holds him")
	if on == null:
		return
	# You stand over him.
	_hear(true)
	var seat := on.seat_position()
	await _you(Vector3(seat.x, seat.y - 0.35, seat.z + 1.2), seat + Vector3.UP * 0.6)
	await wait_until(func() -> bool: return _said("Bench is taken, farmer."), 60 * 8)
	check(_said("Bench is taken, farmer."), "stood over, he says it's taken (%s; %s)" % [spoke, q.log])
	check(not sarge.has_meta(&"asleep") and q._sarge_place() != null, "awake, and he's not moved")
	# (A look round at a man stood him up out of a spot's seat: his brain only knew a card table's.)
	(sarge.get_node(^"Brain") as CivilianBrain).showing = {"what": &"look", "who": q.player(), "at": q.player().global_position, "for": 2.0, "t": 0.0, "aside": Vector3.INF}
	await physics_frames(60)
	check(q._sarge_place() != null and String(sarge.pose).begins_with("sit"), "and a look round doesn't stand him up (%s)" % sarge.pose)
	# The sheriff's another matter.
	q.player().global_position += Vector3(12, 0, 6)
	var c := TownQuirks.chore_of(sarge)
	StoryState.set_fact("nolaw.deputy", true)
	check(q.is_sheriff(&"doctor") == StoryState.has_fact("nolaw.deputy"), "the doctor's sheriff once there's no other")
	c.up_for(q.player(), 3.0)
	await physics_frames(60 * 2)
	check(q._sarge_place() == null and not String(sarge.pose).begins_with("sit"), "he's on his feet for the sheriff (%s)" % sarge.pose)
	await wait_until(func() -> bool: return q._sarge_place() != null, 60 * 15)
	check(q._sarge_place() != null, "and down again once he's gone by")
	_hear(false)


func test_two_at_its_west_end() -> void:
	await _day(5, 13.5, {&"drifter": ["jail_bench_w", "sit"], &"town_drunk": ["sarge_store", "sit"]})
	var man := folk.folk_man(&"drifter")
	await wait_until(func() -> bool: return q.bench.place(&"west").seated == man, 60 * 20)
	check(man != null and q.bench.place(&"west").seated == man and not q.bench.loose, "a man sits at the west end and it holds (%.0f kg)" % q.bench.joint_load(q.bench.definition.joints[0]))
	# (You're the second: the player's own weight.)
	var p := q.player()
	var mid := q.bench.place(&"middle")
	await _you(mid.seat_position() + Vector3(0, -0.4, 0.9), mid.seat_position())
	_hear(true)
	check(mid.sit(p), "and you sit down by him")
	await wait_until(func() -> bool: return q.bench.loose, 60 * 3)
	check(q.bench.loose, "it goes over")
	check(man.limp or man.pose != &"sit", "and he with it")
	await wait_until(func() -> bool: return not _logged("quirk.bench.tip").is_empty(), 60 * 14)
	check(q.down.has("bench"), "it's down till it's put back")
	check(not _logged("quirk.bench.tip").is_empty(), "somebody says so (%s)" % [q.log])
	# Nobody looking, hours on.
	p.global_position += Vector3(60, 0, 5)
	q.down["bench"] = -100.0
	await physics_frames(60)
	check(not q.bench.loose, "put back when nobody's by")
	_hear(false)


## Whether his palm lies on `prop`: its wood within a hand's thickness under it.
func _on_it(man: HumanBody, side: String, prop: KitProp) -> bool:
	var at := man.palm(side)
	for m in prop.get_members():
		var p := m.global_transform.affine_inverse() * at
		var over := (p.abs() - m.size * 0.5).max(Vector3.ZERO).length()
		if over < 0.09:
			return true
	return false


func test_the_undertaker_offers() -> void:
	await _you(q.coffin.global_position + Vector3(6, 0.1, 6), q.coffin.global_position)
	_hear(true)
	await _day(5, 10.0, {&"undertaker": ["undertaker_walk", "work"], &"loudmouth": ["coffin_lean", "lean_on"]})
	await wait_until(func() -> bool: return _said("Try it for size. No charge for trying.") or _said("Pine's cheaper this week."), 60 * 25)
	var man := folk.folk_man(&"loudmouth")
	var c := TownQuirks.chore_of(man)
	check(c != null and c.kind == &"lean_on" and c.busy(), "a man leans on it (%s)" % (c.kind if c else &"none"))
	if c != null and c.busy():
		# His hands on the lid itself, not short of it: under each palm there's the coffin.
		check(await wait_until(func() -> bool: return _on_it(man, "l", q.coffin) and _on_it(man, "r", q.coffin), 60 * 20), "both his hands on its lid (%s, %s)" % [man.palm("l"), man.palm("r")])
	check(spoke.any(func(s: Array) -> bool: return s[0] == "undertaker" and String(s[1]) in ["Try it for size. No charge for trying.", "Pine's cheaper this week."]), "and the undertaker offers (%s)" % [spoke])
	# You, stopped by it.
	folk._person(&"loudmouth")["day"] = [{"from": 0.0, "in": "saloon", "do": "home"}]
	q._said.erase("coffin")
	q.log.clear()
	var at := q.coffin.global_position
	await _you(Vector3(at.x, at.y - 0.5, at.z + 1.0), at)
	await wait_until(func() -> bool: return not _logged("quirk.coffin").is_empty(), 60 * 8)
	check(not _logged("quirk.coffin").is_empty(), "he offers you it too")
	# Shot off its trestles, there's nothing to try.
	q.coffin.go_loose(Vector3(0, 0, 2))
	check(not q.holds("coffin_out"), "in the street it's no offer")
	q.coffin.stand_again()
	_hear(false)


func test_a_shot_by_the_rail() -> void:
	await _day(5, 15.0, {&"rancher": ["saloon_walk", "stand"], &"drifter": ["saloon_porch", "lean"]})
	var tied := street_horses_at_rail()
	var where := q.rail.to_global(Vector3(2.7, 1.2, -3.0))
	q.player().global_position = q.rail.to_global(Vector3(20.0, 0.1, -3.0))
	# Far off, he only starts.
	Events.shot_fired.emit(where + Vector3(40, 0, 0), Vector3.UP, q.player())
	await physics_frames(60 * 3)
	check(q.rail.stands() and q.bolted == null, "a shot down the street and the rail stands")
	_hear(true)
	Events.shot_fired.emit(where, Vector3.UP, q.player())
	await wait_until(func() -> bool: return q.bolted != null, 60 * 4)
	check(q.bolted != null and not q.rail.stands(), "one by it, and a horse has the post up")
	if q.bolted == null:
		return
	var h := q.bolted
	var was := h.global_position
	await wait_until(func() -> bool: return q.bolt == null, 60 * 45)
	check(h.global_position.distance_to(was) > 30.0, "he's away down the street (%.0f m)" % h.global_position.distance_to(was))
	check(street_horses_at_rail() == 0 and q._ties.size() == tied, "the others stand loose")
	await wait_until(func() -> bool: return _said("The smith said Tuesday. He said Tuesday a month of Tuesdays."), 60 * 60)
	check(not _logged("quirk.rail.gone").is_empty(), "his owner finds him gone (%s)" % [q.log])
	check(_said("The smith said Tuesday. He said Tuesday a month of Tuesdays."), "and the smith said Tuesday (%s)" % [spoke])
	# Put back unseen, on the same post.
	q.player().global_position = Vector3(300, q.player().global_position.y, 60)
	q._owner_over()
	q.down["rail"] = -100.0
	await physics_frames(60)
	check(q.rail.stands() and street_horses_at_rail() == tied and q.rail.rot.has("post0"), "the rail's propped up again and the horses back (%d of %d)" % [street_horses_at_rail(), tied])
	check(not q.holds("horse_gone"), "nobody's horse is gone now")
	_hear(false)


## Shot at from the west he goes east, past the next two horses, and the rail he drags catches on them: he doesn't stand
## leaning on it, he tries the other way.
func test_a_rail_caught_on_the_next_horse() -> void:
	await _day(5, 15.0, {&"rancher": ["saloon_walk", "stand"]})
	q.player().global_position = q.rail.to_global(Vector3(-9.0, 0.1, 9.0))
	Events.shot_fired.emit(q.rail.to_global(Vector3(-4.3, 1.2, 4.0)), Vector3.UP, q.player())
	await wait_until(func() -> bool: return q.bolted != null, 60 * 4)
	if not check(q.bolted != null, "a shot from the west has the post up too"):
		return
	var h := q.bolted
	var was := h.global_position
	await wait_until(func() -> bool: return q.bolt == null, 60 * 45)
	check(h.global_position.distance_to(was) > 20.0, "and he's away with it (%.0f m)" % h.global_position.distance_to(was))


func test_payday_s_short_rails() -> void:
	var s := q.street()
	var before := s.horses.size()
	q.player().global_position = Vector3(400, q.player().global_position.y, 80)
	await _day(5, 20.0, {&"storekeeper": ["store_walk", "stand"]})
	check(s.horses.size() == before and q.payday.horses.is_empty(), "an ordinary night has the horses it had")
	await _day(8, 20.5, {&"storekeeper": ["store_walk", "stand"]})
	await physics_frames(60 * 5)
	var pd := q.payday
	check(pd.horses.size() >= 4, "payday, the late men's horses are in (%d of %d)" % [pd.horses.size(), (pd.rule().late as Array).size()])
	check(pd.dock_horse() != null, "one at the store's dock")
	check(pd.horses.any(func(e: Dictionary) -> bool: return (e.at as Dictionary).has("wheel")), "one at a wagon's wheel")
	check(pd.horses.any(func(e: Dictionary) -> bool: return (e.at as Dictionary).has("rail")), "one in what was left of the rails")
	for i in s.horses.size():
		for j in range(i + 1, s.horses.size()):
			var a := s.horses[i]
			var b := s.horses[j]
			if is_instance_valid(a) and is_instance_valid(b) and pd.horses.any(func(e: Dictionary) -> bool: return e.horse == a or e.horse == b):
				check(Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length() > 1.0, "no horse stands in another")
	check(pd.dung_at("general_store").size() >= 1, "and what he leaves is on the dock (%d)" % pd.dung_at("general_store").size())
	check(_logged("quirk.dock").is_empty(), "he's not wasted his breath with nobody by")
	_hear(true)
	if pd.dock_horse() != null:
		await _you(pd.dock_horse().global_position + Vector3(8, 0.1, 6), pd.dock_horse().global_position)
	await wait_until(func() -> bool: return _said("Not on my dock post. Not again."), 60 * 15)
	check(_said("Not on my dock post. Not again."), "the storekeeper minds it (%s, %s)" % [spoke, folk.state.get(&"storekeeper")])
	# What's saved.
	var d := q.to_dict()
	check((d.payday.dung as Array).size() == pd.dung.size() and (d.payday.dung as Array).size() > 0, "what's on the walks is kept in a save")
	# Sunday they've gone; the dock's as they left it.
	q.player().global_position = Vector3(400, q.player().global_position.y, 80)
	await _day(9, 10.0, {})
	await physics_frames(60 * 2)
	check(pd.horses.is_empty() and s.horses.size() == before, "Sunday the horses are gone")
	check(not pd.dung_at("general_store").is_empty(), "and what they left isn't")
	# Monday he's out with the broom.
	spoke.clear()
	var piles := pd.dung_at("general_store").map(func(x: Dictionary) -> Node: return x.node)
	await _day(10, 8.0, {&"storekeeper": ["store_walk", "stand"]})
	await wait_until(func() -> bool: return pd.dung_at("general_store").is_empty() and pd.sweeping.is_empty(), 60 * 90)
	check(pd.dung_at("general_store").is_empty(), "Monday he sweeps it off (%s)" % [pd.sweeping])
	check(_said("God damn payday, and God damn every horse that ever came to it."), "and swears (%s)" % [spoke])
	await physics_frames(60)
	for n: Node3D in piles:
		if is_instance_valid(n):
			check((n as KitProp).loose, "it's in the street")
	check(folk.state.get(&"storekeeper") != &"called", "and he goes back to his day")
	_hear(false)
