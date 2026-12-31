extends TestCase
## No Law, beat 3 (#773; NoLawMurder, config/moments/no_law_murder.json): at night at the saloon
## yard's card table, a stranger sits in the free chair, Cody walks in shouting at Earl, the game
## stops and you're held in your seat, the stranger tells you not to move, Cody kicks Earl's chair
## out, shoots him where he lies (down through his collarbone since #1057: down and bleeding), says there's no law to save him and walks out; the
## room quiet till the barman's "Jesus, Cody, my chair!". After: you're let go, Earl's body stays,
## the drifter and the miner leave, StoryState has what you saw. Not at the table, it happens all
## the same. And the townsfolk after a shot (the cards playtest): cries by turns, not all at once.

var holder: Node
var valley: ValleyWorld
var said: Array = []  # [physics frame, speaker id, text, the act's t, msec]


## A fresh valley for each test (Earl's only murdered once).
func before_each() -> void:
	ValleyFolk.murder_auto = true
	StoryState.clear("nolaw.")
	await _new_valley()


## The valley built again (the scene's reload, as after Backspace).
func _new_valley() -> void:
	if holder != null:
		holder.queue_free()
		await physics_frames(3)
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	said.clear()
	if not Events.spoke.is_connected(_on_spoke):
		Events.spoke.connect(_on_spoke)
	await physics_frames(5)


func after_each() -> void:
	ValleyFolk.murder_auto = true
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)


func _on_spoke(who: Node, text: String) -> void:
	var id := String((who as HumanBody).person_id) if who is HumanBody else "?"
	said.append([Engine.get_physics_frames(), id, text, _folk().murder.t if _folk() and _folk().murder and is_instance_valid(_folk().murder) else -1.0,
			Engine.get_physics_frames() * 1000 / Engine.physics_ticks_per_second])


func _folk() -> ValleyFolk:
	return valley.folk if valley and is_instance_valid(valley) else null


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _clock() -> DayCycle:
	return valley.get_node(^"DayCycle") as DayCycle


func _chair(c: String) -> KitProp:
	return _folk().props["chair_" + c] as KitProp


## The clock to `h` and everyone at their posts.
func _at(h: float) -> void:
	_clock().set_time(h)
	await physics_frames(1)
	_folk()._look = 0.0
	await physics_frames(60)


## Sat in chair `c` (E, behind it, facing it).
func _sit(c: String) -> void:
	var p := _player()
	var ch := _chair(c)
	p.global_position = Seating.spot(ch) - ch.global_basis.z * 0.5
	p.velocity = Vector3.ZERO
	var to := ch.global_basis.z
	p.rotation.y = atan2(-to.x, -to.z)
	await physics_frames(2)
	p.seat.use()
	await physics_frames(10)


func _lines_of(id: String) -> Array:
	return said.filter(func(s: Array) -> bool: return s[1] == id).map(func(s: Array) -> String: return s[2])


func test_the_murder_with_you_sat_at_the_table() -> void:
	ValleyFolk.murder_auto = false
	await _at(21.0)
	var f := _folk()
	var p := _player()
	# The south chair (the playtest's): the stranger's way to the north one goes round the table.
	await _sit("s")
	check(p.seat.seated() and _chair("s").seated == p, "sat in the south chair (%s)" % p.seat.report())
	var earl := f.folk_man(&"earl")
	check(earl != null and _chair("w").seated == earl, "Earl at the table")
	# The clock at its hour on the first night: it starts.
	ValleyFolk.murder_auto = true
	await _at(22.0)
	var m := f.murder as NoLawMurder
	check(m != null, "it starts at 22:00 (%s)" % f.report())
	if m == null:
		return
	var sat := await wait_until(func() -> bool: return m._str_state == &"sat", 60 * 30)
	check(sat and _chair("n").seated == m.stranger, "the stranger sits in the free (north) chair (%s)" % m.result())
	check(m.events.any(func(e: Array) -> bool: return String(e[1]).begins_with("the stranger sits")) and m.state == &"stranger", "sat before Cody comes in (%s)" % [m.events])
	check_eq(_lines_of("stranger"), ["Evening. Harlan, isn't it? Sit with me a while, if you've no objection."], "his first line first")
	var stopped := await wait_until(func() -> bool: return m.state not in [&"stranger", &"come"], 60 * 40)
	check(stopped, "Cody comes up to Earl (%s)" % m.result())
	check(f.cards.state == &"stopped" and f.cards.stop_reason == &"cody" and f.cards.holds.has(&"cody"), "the game stopped and held (%s)" % f.cards.state)
	# He shouts at Earl as he walks into the yard (Sean, 2026-11-12), before he's up at the table:
	# the accusation before the game stops, and the stranger's warning after it.
	var ev: Array = m.events.map(func(e: Array) -> String: return String(e[1]))
	var acc := ev.find("Cody accuses Earl")
	var stop := -1
	for i in ev.size():
		if ev[i].begins_with("the game stops"):
			stop = i
	check(acc >= 0 and acc == ev.find("Cody comes in") + 1 and acc < stop, "Cody shouts as he comes in, before he's at the table (%s)" % [ev])
	check_eq(_lines_of("cody").slice(0, 1), ["Earl, you cheating son of a bitch!"], "his shout")
	var shout_i := -1
	var warn_i := -1
	for i in said.size():
		if said[i][2] == "Earl, you cheating son of a bitch!" and shout_i < 0:
			shout_i = i
		if String(said[i][2]).begins_with("Don't move") and warn_i < 0:
			warn_i = i
	check(shout_i >= 0 and warn_i > shout_i, "the stranger's warning after the shout (%d, %d)" % [shout_i, warn_i])
	check(m.you_held and p.seat.held(), "you're held in your seat")
	check(p.seat.breakers.has(&"cody"), "E would get you up against his word (#1284: no beat holds you against a verb)")
	check(_lines_of("stranger").any(func(l: String) -> bool: return l.begins_with("Don't move")), "the stranger tells you not to move (%s)" % [_lines_of("stranger")])
	var shot := await wait_until(func() -> bool: return m.shots > 0, 60 * 20)
	check(shot, "Cody shoots (%s)" % m.result())
	# Kicked out of his chair, Earl isn't "a man down" before the shot (#1529: three men said so).
	var down := said.filter(func(s: Array) -> bool: return "man down by" in String(s[2]) or "went down by" in String(s[2]))
	check(down.is_empty(), "nobody calls a man down before the shot (%s)" % [down])
	var r := m.result()
	check(r.chair_loose and r.earl_fell, "Earl's chair kicked out from under him (%s)" % r)
	# #1248 (the blind playtest, 2026-11-25): the card table went over with Earl's chair, and in saloon B
	# it lay on the way out. The table stands, and the other chairs (the stranger's, yours) with it.
	var table := f.props.table as KitProp
	check(table != null and not table.loose, "the card table still standing after the kick (%s)" % (table.global_position if table else Vector3.INF))
	if table != null:
		var feet := 0
		for i in 4:
			if table._has_footing(table.get_member(StringName("%s/foot%d" % [table.structure_id, i]))):
				feet += 1
		check_eq(feet, 4, "on its four feet")
		check(int(f.cards.report().cards_on_table) > 0, "the cards still on it (%s)" % f.cards.report())
	# His fall off the chair bruised him, no more (#1248: logged as four "hits" before the shot).
	check(earl.physiology.injuries() <= 1, "no injury but Cody's ball (%d wounds, %d bruises)" % [earl.physiology.wounds, earl.physiology.bruises])
	# Down and bleeding, not shot dead (Sean, 2026-11-17, #1057): the ball through his collarbone,
	# what it does the body's.
	await physics_frames(20)
	check(not earl.wounds.is_empty() and (earl.physiology.total_bleed_rate() > 1.0 or not earl.physiology.alive),
			"Earl shot and bleeding (%s)" % earl.physiology.describe())
	check(m.shots == 1, "one shot (%d)" % m.shots)
	check(p.seat.seated(), "you're still sat")
	var over := await wait_until(func() -> bool: return m.done, 60 * 60)
	r = m.result()
	check(over and r.end == "done", "it plays out (%s)" % r)
	check(_lines_of("cody").any(func(l: String) -> bool: return "no law" in l), "no law to save him (%s)" % [_lines_of("cody")])
	var evs: Array = m.events.map(func(e: Array) -> String: return String(e[1]))
	var gloat_i := evs.find("Cody: no law")
	var shot_i := -1
	for i in evs.size():
		if evs[i].begins_with("Cody shoots Earl") and shot_i < 0:
			shot_i = i
	check(gloat_i >= 0 and shot_i > gloat_i, "his word over Earl before the shot (#1362: %s)" % [evs])
	# No sheriff.care in this valley (the road not played): the drink and his word on the sheriff,
	# not what he's heard of you.
	var sl := _lines_of("stranger")
	check(sl.has("What'll you take? ... No, put your money up. I asked you.") and sl.has("I only met him the once. He seemed a good man. He didn't deserve that."), "the stranger's drink and his word on the sheriff, before Cody (%s)" % [sl])
	check(not sl.any(func(l: String) -> bool: return "the sheriff in" in l or "East Road" in l), "nothing of you and the sheriff (%s)" % [sl])
	check(_lines_of("barkeep").has("Jesus, Cody, my chair!"), "the barman's first words")
	check(m.events.any(func(e: Array) -> bool: return e[1] == "the barkeep by Earl"), "the barkeep comes round to Earl (%s)" % [m.events.slice(-6)])
	check_eq(int(f.cards.report().cards_on_table), 0, "and gathers the cards")
	# A gun on the stranger as he goes: he looks at you and says nothing (his gun lines cut, #1362),
	# and he goes without a word (`after.word` cut).
	check(not _lines_of("stranger").any(func(l: String) -> bool: return "Remember that" in l), "no leaving word (%s)" % [_lines_of("stranger")])
	if m.stranger != null and is_instance_valid(m.stranger):
		var n := _lines_of("stranger").size()
		Events.deed.emit(p, &"aim_at", m.stranger, p.global_position)
		await physics_frames(2)
		check(_lines_of("stranger").size() == n, "the stranger says nothing to a gun on him (%s)" % [_lines_of("stranger")])
	# The room quiet from the shot to the barman's line: nobody else says a word.
	var shot_t := -1.0
	for e: Array in m.events:
		if String(e[1]).begins_with("Cody shoots"):
			shot_t = float(e[0])
			break
	var chair_t := INF
	for s: Array in said:
		if s[2] == "Jesus, Cody, my chair!":
			chair_t = float(s[3])
	var talk := said.filter(func(s: Array) -> bool: return float(s[3]) > shot_t and float(s[3]) < chair_t and s[1] != "cody")
	check(talk.is_empty(), "the room quiet till the barman (%s)" % [talk])
	check(_lines_of("barkeep").size() <= 1 or _lines_of("barkeep")[0] == "Jesus, Cody, my chair!", "the barman's first words are those (%s)" % [_lines_of("barkeep")])
	# Sat still through it (#1284; #1060's playtest: never mentioned again): the room keeps it, and it's news.
	check(_night_news(&"sat_still") > 0, "sitting still through it is news (%s)" % [m.did])
	check(not _regard_kept(&"sat_still").is_empty(), "and the room's regard keeps it")
	# After: let go, Earl stays, the men leave, the facts.
	check(not p.seat.held(), "let go")
	check(f.folk_man(&"earl") == earl and earl.is_inside_tree(), "Earl's body stays")
	# Down and breathing when it's over (#1057): the carry's, and he dies by his own clock.
	check(String(f.state[&"earl"]) == "dead" or earl.physiology.alive, "Earl breathing, or dead to the folk (%s)" % f.state[&"earl"])
	var gone := await wait_until(func() -> bool: return not f.people.has(&"cody") and not f.people.has(&"stranger"), 60 * 90)
	var touching := []
	if not gone and m.stranger != null and is_instance_valid(m.stranger):
		var q := PhysicsShapeQueryParameters3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.3
		cap.height = 1.6
		q.shape = cap
		q.transform = Transform3D(Basis(), m.stranger.global_position + Vector3.UP * 0.9)
		q.collision_mask = Layers.WORLD
		for hit: Dictionary in valley.get_world_3d().direct_space_state.intersect_shape(q, 12):
			touching.append(str((hit.collider as Node).get_path()).get_slice("/Valley/", 1))
	check(gone, "Cody and the stranger walk off down the street and are gone (%s; the stranger %s at %s by %s, his way left %s)" % [m.result().events.slice(-3), m._str_state,
			m.stranger.global_position if m.stranger != null and is_instance_valid(m.stranger) else "gone", touching, m._str_route])
	check(String(f.state[&"drifter"]) in ["going", "out"] and f.kept_out.has(&"drifter"), "the drifter leaves (%s)" % f.state[&"drifter"])
	check_eq(StoryState.get_fact("nolaw.murder"), "done", "nolaw.murder")
	check_eq(StoryState.get_fact("nolaw.seen_from"), "table", "seen from the table")
	check_eq(StoryState.get_fact("nolaw.witnessed"), true, "you witnessed it")
	check(StoryState.get_fact("nolaw.earl") in ["alive", "dead"], "nolaw.earl (%s)" % StoryState.get_fact("nolaw.earl"))
	p.seat.use()
	await physics_frames(10)
	check(not p.seat.seated(), "E stands you up now")
	# Once only: not again this run.
	await _at(23.0)
	check(f.murder == m, "not started again")


func test_away_from_the_table_it_happens_all_the_same() -> void:
	ValleyFolk.murder_auto = false
	await _at(21.0)
	var f := _folk()
	var p := _player()
	# Out on the street, 40 m east of the yard's table.
	p.global_position = f.cards.centre() + Vector3(40.0, 0.0, 12.0)
	p.global_position.y = f.ground(p.global_position.x, p.global_position.z) + 0.1
	await physics_frames(10)
	var m := f.start_murder() as NoLawMurder
	check(m != null, "started")
	var over := await wait_until(func() -> bool: return m.done, 60 * 120)
	var r := m.result()
	check(over and r.end == "done", "it plays out (%s)" % r)
	check(not m.you_held, "nobody held you")
	check(not m.cheater.wounds.is_empty(), "Earl shot (%s)" % r.get("earl", ""))
	check_eq(StoryState.get_fact("nolaw.seen_from"), "heard", "heard it")
	check_eq(StoryState.get_fact("nolaw.witnessed"), false, "not a witness")


## What lies between Cody's muzzle and where he aims doesn't save Earl (#925; since #1057 his
## collarbone, not his head): a piece of his chair held on the line as Cody stands over him. Before, the ball stopped in whatever lay on its line
## (a chair leg, Earl's own neck or arm): of 16 murders in fresh valleys 2 left him alive after all
## three shots, by how his ragdoll happened to lie.
func test_a_chair_leg_over_his_face_doesnt_save_him() -> void:
	ValleyFolk.murder_auto = false
	await _at(21.0)
	var f := _folk()
	var p := _player()
	p.global_position = f.cards.centre() + Vector3(40.0, 0.0, 12.0)
	p.global_position.y = f.ground(p.global_position.x, p.global_position.z) + 0.1
	await physics_frames(10)
	var m := f.start_murder() as NoLawMurder
	check(m != null, "started")
	var over_him := await wait_until(func() -> bool: return m.state == &"stand_over" or m.done, 60 * 60)
	check(over_him and not m.done, "Cody stands over Earl (%s)" % m.state)
	if m.done:
		return
	# A loose bar (a chair's leg, lying still) across the line from his gun to Earl's head, a hand
	# from the head, kept there till he fires.
	var leg := RigidBody3D.new()
	leg.collision_layer = Layers.WORLD
	leg.freeze = true
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.3, 0.3, 0.06)
	shape.shape = box
	leg.add_child(shape)
	valley.add_child(leg)
	var gun := m.victim.held_gun as RevolverModel
	# Where the ball went (#1529's CI red: Earl unhurt with the line to him clear).
	var hits: Array = []
	var on_hit := func(info: Dictionary) -> void:
		var c: Variant = info.get("collider")
		hits.append("%s%s at %s (%s)" % [String((c as Node).name) if c is Node else "?",
				(" " + String(info.member_id)) if String(info.get("member_id", "")) != "" else "",
				str((info.position as Vector3).snapped(Vector3.ONE * 0.01)), "through" if info.get("penetrated", false) else "stopped"])
	Events.bullet_hit.connect(on_hit)
	var across := 0
	while m.shots == 0 and not m.done and across < 60 * 10:
		var head := m._aim_point()
		var from := gun.muzzle.global_position if gun != null else m.victim.global_position + Vector3.UP * 1.2
		var dir := (from - head).normalized()
		leg.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT), head + dir * 0.22)
		across += 1
		await physics_frames(1)
	check(m.shots > 0, "he fires (%s)" % m.result())
	await physics_frames(10)
	Events.bullet_hit.disconnect(on_hit)
	check(not m.cheater.wounds.is_empty(), "the ball's in Earl, the leg in the way or not (%s; shots %d; %s; the ball: %s; aim %s, Earl's %s at %s)" % [m.cheater.physiology.describe(), m.shots,
			m.events.slice(-8).map(func(e: Array) -> String: return String(e[1])), hits, str(m._aim_point().snapped(Vector3.ONE * 0.01)),
			m._aim_part().name, str((m._aim_part() as Node3D).global_position.snapped(Vector3.ONE * 0.01))])
	check(m.shots == 1, "the first shot (%d)" % m.shots)
	leg.queue_free()


func test_after_a_shot_they_cry_out_by_turns() -> void:
	ValleyFolk.murder_auto = false
	await _at(21.0)
	var f := _folk()
	var at := f.cards.centre() + Vector3(0.0, 1.2, 3.0)
	said.clear()
	Events.noise.emit(at, 1.0, &"gunshot", _player())
	Events.shot_fired.emit(at, Vector3.UP, _player())
	await physics_frames(60 * 4)
	var cries := said.filter(func(s: Array) -> bool: return s[1] != "?")
	check(cries.size() >= 1, "someone cries out (%s)" % [cries])
	var ticks := {}
	var texts := {}
	for c: Array in cries:
		ticks[c[0]] = true
		check(not texts.has(c[2]) or int(c[4]) - int(texts[c[2]]) > CivilianBrain.SAME_LINE_MS, "nobody says the same line in the same breath (%s)" % c[2])
		texts[c[2]] = c[4]
	check(cries.size() < 2 or ticks.size() > 1, "not all in the same instant (%s)" % [cries])
	var by := {}
	for c: Array in cries:
		by[c[1]] = int(by.get(c[1], 0)) + 1
	for id: String in by:
		check(by[id] <= 2, "%s says at most two lines in 4 s (%d)" % [id, by[id]])


func test_a_gun_drawn_by_the_table_is_noticed() -> void:
	ValleyFolk.murder_auto = false
	await _at(21.0)
	var f := _folk()
	var p := _player()
	# Stood by the table, between the bar and it, a while, so they've seen you.
	p.global_position = f.cards.centre() + Vector3(-1.8, 0.0, 0.0)
	# On the bar room's floor (#1304: the street's ground under it put you in the floor, pushed out up or down by luck).
	p.global_position.y = f.floor_under(p.global_position.x, p.global_position.z, f.cards.centre().y) + 0.1
	await physics_frames(60 * 2)
	said.clear()
	Events.deed.emit(p, &"draw", null, p.global_position)
	await physics_frames(20)
	var lines := said.filter(func(s: Array) -> bool: return s[2] in CivilianBrain.LINES[&"gun_out"])
	check(not lines.is_empty(), "someone minds the gun (%s)" % [said])



# --- A reset (#864, review A5) -----------------------------------------------------------------

## The murder's places are the valley folk's: none dropped for a misspelt name.
func test_the_murders_places_are_all_the_folks() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://config/moments/no_law_murder.json"))
	var names: Array = d.cody.get("in", []) + d.cody.get("out", []) + d.stranger.get("in", [])
	check(names.size() >= 4, "it names its ways (%s)" % [names])
	for n: String in names:
		check(_folk().places.has(StringName(n)), "%s is a place" % n)


## After the murder, Backspace (a fresh start) and the night again: it plays again.
func test_after_a_reset_the_murder_plays_again() -> void:
	ValleyFolk.murder_auto = false
	await _at(21.0)
	# What the murder leaves the story (test_the_murder_with_you_sat_at_the_table plays it).
	StoryState.set_fact("nolaw.murder", "done")
	StoryState.set_fact("nolaw.earl", "dead")
	ValleyFolk.murder_auto = true
	await _at(22.0)
	check(_folk().murder == null, "not again in the same game (%s)" % _folk().report())
	GameReset.clear_statics()  # Backspace's, before the reload
	await _new_valley()
	ValleyFolk.murder_auto = false
	await _at(21.0)
	ValleyFolk.murder_auto = true
	await _at(22.0)
	var m := _folk().murder as NoLawMurder
	check(m != null and not m.done, "it plays again (%s)" % _folk().report())
	if m != null:
		m.reset()


## Over before Cody came in (no Earl at the table): nothing written, and it comes again.
func test_a_murder_over_before_it_played_writes_nothing_and_comes_again() -> void:
	ValleyFolk.murder_auto = false
	await _at(12.0)
	var first := _folk().start_murder() as NoLawMurder
	check(first != null and first.done and not first.played, "over before it began (%s)" % (first.result() if first else {}))
	check(not StoryState.has_fact("nolaw.murder"), "nothing in the story")
	var first_id := first.get_instance_id() if first else 0
	ValleyFolk.murder_auto = true
	await _at(21.0)  # its hours yet to come: the spent one's let go
	_folk()._murder_again = 0  # (not a minute's wait)
	await _at(22.0)
	var m := _folk().murder as NoLawMurder
	check(m != null and m.get_instance_id() != first_id and not m.done, "a new one at its hour (%s)" % _folk().report())
	if m != null:
		m.reset()


## The first night slept through (#1879: #1847's blind runs lost it to the fast clock): nothing written, and
## the next night, a Sunday, the clock left to run at x1 to its hour, it comes with you away from the table.
func test_a_first_night_missed_comes_the_next_night_at_x1() -> void:
	var f := _folk()
	var c := _clock()
	await _at(19.0)
	c.pass_hours(PlayerSleep.hours_to_dawn(c.time_of_day))
	Events.hours_passed.emit(11.0, &"sleep")
	f._look = 0.0
	await physics_frames(60)
	check_eq(c.day, 2, "day 2 (%s)" % c.get_clock_text())
	check(not StoryState.has_fact("nolaw.murder"), "nobody murdered while you slept (%s)" % f.report())
	for h: float in [9.0, 14.0, 19.6]:
		await _at(h)
		check(f.murder == null, "not at %.1f" % h)
	var earl := f.folk_man(&"earl")
	var sat := await wait_until(func() -> bool: return _chair("w").seated == earl, 60 * 60)
	check(sat, "Earl back at the table the second night (%s)" % f.state.get(&"earl"))
	await _at(21.9)
	var was_held := c.held
	c.held = false
	c.time_scale = 1.0  # a player's clock: 11 s of play to the hour
	var came := await wait_until(func() -> bool: return f.murder != null, 60 * 40)
	check(came and c.time_of_day >= 22.0 and c.time_of_day < 22.2, "it comes at its hour at x1 (%.2f, %s)" % [c.time_of_day, f.report()])
	var m := f.murder as NoLawMurder
	if m != null:
		var shot := await wait_until(func() -> bool: return m.done or m.shots > 0, 60 * 120)
		check(shot and m.shots > 0, "and plays to Cody's shot (%s)" % m.result())
		check_eq(int((StoryState.when.get("nolaw.murder", [0, 0.0]) as Array)[0]), 2, "written on day 2")
	c.held = was_held


# --- The hold (SceneHold, #1050) ---------------------------------------------------------------

## An armed man by the table, spoiling for it: while the scene holds, he never takes Cody on (Sean's
## No Law case on #1050: the shooter downed by a townsman before you'd done anything), and the murder
## plays out.
func test_an_armed_townsman_leaves_cody_be_while_its_held() -> void:
	ValleyFolk.murder_auto = false
	await _at(21.0)
	var f := _folk()
	var p := _player()
	p.global_position = f.cards.centre() + Vector3(30.0, 0.0, 10.0)
	p.global_position.y = f.ground(p.global_position.x, p.global_position.z) + 0.1
	var guard := HumanBody.new()
	guard.person_id = &"guard"
	guard.name = "Guard"
	guard.rng_seed = 1050
	guard.has_gun = true
	var ob := OutlawBrain.new()
	ob.name = "Brain"
	ob.temper = 1.0
	ob.nerve = 99.0
	guard.add_child(ob)
	# Across the hall from the table, 6.2 m (inside the hold's 7 m): at 3 m he stood where Cody's
	# shot down into Earl passes (1.85 m off its line, DeedWatch's 2.2 m: "shot at"), and a man a
	# cast man shoots at may answer him (#1568, main 6407: he shot Cody). Cody fires down at a man
	# on the floor from over him: its line meets the floor within ~3 m.
	var at := f.hall_point("saloon", [10.84, 0.95, 13.3])
	at.y = f.floor_under(at.x, at.z, at.y + 0.3) + 0.05
	valley.add_child(guard)
	guard.global_position = at
	print("    the guard %s, %.1f m from the table" % [at, Vector2(at.x - f.cards.centre().x, at.z - f.cards.centre().z).length()])
	await physics_frames(5)
	var m := f.start_murder() as NoLawMurder
	check(m != null and m.scene_hold != null and m.scene_hold.on, "started, held (%s)" % (m.scene_hold.report() if m and m.scene_hold else {}))
	var on_cody := []
	var seen := []
	var watch := func(actor: Node, kind: StringName, target: Node, _w: Vector3) -> void:
		if m.victim != null and target == m.victim and actor != m.victim and kind in [&"shoot_at", &"hit", &"kill"]:
			on_cody.append([String(actor.name), String(kind)])
		# (what set him on: #1568's was Cody's shot at Earl read as "at" the guard)
		if (actor == m.victim and target == guard) or (actor == guard and seen.size() < 8):
			seen.append([String(actor.name), String(kind), String(target.name) if target else "", "%.2f" % m.t, "held %s" % (m.scene_hold.on if m.scene_hold else false)])
	Events.deed.connect(watch)
	var cody_in := await wait_until(func() -> bool: return m.victim != null, 60 * 90)
	check(cody_in, "Cody comes in (%s)" % m.result())
	if cody_in:
		ob.relations.provoke(m.victim)  # he's for taking Cody on: the hold keeps him off it
	var over := await wait_until(func() -> bool: return m.done, 60 * 120)
	Events.deed.disconnect(watch)
	var r := m.result()
	check(over and r.end == "done", "it plays out (%s)" % r)
	check(on_cody.is_empty(), "nobody shot at or hit Cody (%s; the guard's and Cody's on him: %s)" % [on_cody, seen])
	check(r.broken == "", "nothing of yours broke it")
	check(StoryState.get_fact("nolaw.murder") == "done" and not m.cheater.wounds.is_empty(), "Earl murdered (%s)" % StoryState.get_fact("nolaw.murder"))
	guard.queue_free()


## Your shot as Cody stands over Earl: it lets go on that frame, the beats stop, Cody's his own man
## (an outlaw's brain) and fights you.
func test_your_shot_breaks_it_and_cody_fights_you() -> void:
	ValleyFolk.murder_auto = false
	await _at(21.0)
	var f := _folk()
	var p := _player()
	p.global_position = f.cards.centre() + Vector3(6.0, 0.0, 4.0)
	p.global_position.y = f.ground(p.global_position.x, p.global_position.z) + 0.1
	await physics_frames(5)
	var m := f.start_murder() as NoLawMurder
	check(m != null, "started")
	var up := await wait_until(func() -> bool: return m.state in [&"kick", &"after_kick", &"draw", &"approach"], 60 * 120)
	check(up, "Cody's at Earl (%s)" % m.result())
	var hold := m.scene_hold
	var f0 := Engine.get_physics_frames()
	var from := p.global_position + Vector3.UP * 1.5
	Events.noise.emit(from, 1.0, &"gunshot", p)
	Events.shot_fired.emit(from, Vector3.UP, p)
	check(not hold.on and hold.ended_frame == f0 and m.broken_by == &"shot", "let go on the shot's frame (%s)" % hold.report())
	check(m.state == &"after" and m.end_reason == &"broken", "the beats stop (%s)" % m.result())
	var cb := m.victim.get_node_or_null(^"Brain") as OutlawBrain if m.victim else null
	check(cb != null, "Cody has a brain of his own")
	if cb != null:
		var fights := await wait_until(func() -> bool: return cb.mood == OutlawBrain.Mood.FIGHTING and cb.target == p, 60 * 4)
		check(fights, "and fights you (mood %s, target %s)" % [cb.mood, cb.target])
	check(not p.seat.held(), "you're nobody's")
	m.reset()


## Your gun drawn as Cody's at Earl (the playtest's 2026-11-17: he then stood over Earl 40 s doing
## nothing): it lets go, and with nobody to fight he walks out the way he came.
func test_your_drawn_gun_breaks_it_and_cody_walks_out() -> void:
	ValleyFolk.murder_auto = false
	await _at(21.0)
	var f := _folk()
	var p := _player()
	p.global_position = f.cards.centre() + Vector3(6.0, 0.0, 4.0)
	p.global_position.y = f.ground(p.global_position.x, p.global_position.z) + 0.1
	await physics_frames(5)
	var m := f.start_murder() as NoLawMurder
	var up := await wait_until(func() -> bool: return m.state in [&"kick", &"after_kick", &"draw", &"approach"], 60 * 120)
	check(up, "Cody's at Earl (%s)" % m.result())
	Events.deed.emit(p, &"draw", null, p.global_position)
	check(m.broken_by == &"draw" and not m.scene_hold.on, "your gun let it go (%s)" % m.scene_hold.report())
	var cody := m.victim
	var from := cody.global_position
	var went := await wait_until(func() -> bool: return m.events.any(func(e: Array) -> bool: return e[1] == "Cody, let be, walks out"), 60 * 20)
	check(went, "he walks out (%s)" % [m.events.slice(-4)])
	await physics_frames(60 * 6)
	check(not is_instance_valid(cody) or cody.global_position.distance_to(from) > 4.0, "and gets on his way")
	m.reset()


## `-- --mission=no_law` (#1125): it started nothing (no such flag; the bridge's town has no folk).
## Its set-up puts the clock before the murder's hour and you in the yard by the table; the clock
## alone then brings Cody in, as on any first night.
func test_the_mission_flag_sets_up_the_night_and_the_clock_brings_the_murder() -> void:
	var f := _folk()
	f.set_up_no_law(ValleyWorld.NO_LAW_HOUR)
	await physics_frames(1)
	f._look = 0.0
	await physics_frames(60)
	check(absf(_clock().time_of_day - ValleyWorld.NO_LAW_HOUR) < 0.05, "the clock at the start (%.2f)" % _clock().time_of_day)
	check(_player().global_position.distance_to(f.cards.centre()) < 12.0, "you in the yard by the table (%.1f m)" % _player().global_position.distance_to(f.cards.centre()))
	check(f.murder == null, "not yet")
	var earl := f.folk_man(&"earl")
	var sat := await wait_until(func() -> bool: return _chair("w").seated == earl, 60 * 60)
	check(sat, "Earl at the table")
	_clock().set_time(22.0)  # the test clock is held: the hour itself
	var came := await wait_until(func() -> bool: return f.murder != null, 60 * 30)
	check(came, "the clock brought the murder")
	if came:
		var m := f.murder as NoLawMurder
		# The bridge's run of it: the start put you on the stranger's way in, and the scene's hold
		# broke on its first frame ("mark"): it never played.
		var shot := await wait_until(func() -> bool: return m.done or m.shots > 0, 60 * 120)
		check(shot and m.shots > 0, "it plays to Cody's shot (%s)" % m.result())
		check_eq(String(m.broken_by), "", "nothing broke the hold")


## What the stranger says at the table by how you cared for the sheriff (no_law.json scene table,
## #1060): both ways for each.
func test_the_strangers_table_talk_knows_the_road() -> void:
	var m := NoLawMurder.new()
	StoryState.set_fact("sheriff.care", "good")
	check_eq(m.table_talk(), ["table_drink", "table_talk", "table_good_man"], "you brought him in: he's heard")
	StoryState.set_fact("sheriff.care", "poor")
	check(m.table_talk().has("table_talk"), "brought in, unpacked: he's heard")
	StoryState.set_fact("sheriff.care", "left him")
	check_eq(m.table_talk(), ["table_drink", "table_talk_left", "table_good_man"], "you left him: he tells you")
	StoryState.clear("sheriff.")
	check_eq(m.table_talk(), ["table_drink", "table_good_man"], "no road played: neither")
	m.free()


# --- #1284: the night's verbs, unarmed (Sean, 2026-11-30): warn Earl, go for Cody, a glass at him ----------

## Sat in the south chair, the murder started.
func _night() -> NoLawMurder:
	ValleyFolk.murder_auto = false
	await _at(21.0)
	await _sit("s")
	return _folk().start_murder() as NoLawMurder


func _press(action: StringName, s := 0.05) -> void:
	Input.action_press(action)
	await physics_frames(maxi(2, int(60.0 * s)))
	Input.action_release(action)
	await physics_frames(2)


## Your view turned onto `man`'s chest (sat, as far as the chair lets you).
func _look_at_man(man: HumanBody) -> void:
	var p := _player()
	var to := man.global_position + Vector3.UP * 1.1 - p.camera.global_position
	var yaw := rad_to_deg(angle_difference(p.rotation.y, atan2(-to.x, -to.z)))
	var pitch := rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
	p.add_look(Vector2(-yaw, pitch - p.get_pitch_degrees()), false)


## How many of the town hold No Law's night news of `verb` (TownNews.night).
func _night_news(verb: StringName) -> int:
	var news := _folk().news
	var n := 0
	for pid: Variant in news.versions:
		for rid: Variant in news.versions[pid]:
			if (news.versions[pid][rid] as Dictionary).get("night", &"") == verb:
				n += 1
	return n


## Who keeps `kind` in their regard of you.
func _regard_kept(kind: String) -> Array:
	var r := _folk().regard
	return r.deeds.keys().filter(func(pid: Variant) -> bool: return (r.deeds[pid] as Dictionary).has(kind))


func test_a_warning_gets_earl_up_and_an_answer() -> void:
	var m := await _night()
	var p := _player()
	var f := _folk()
	var earl := f.folk_man(&"earl")
	check(m.shout_words(p) == "", "nothing to shout before Cody's in")
	var came := await wait_until(func() -> bool: return m.state == &"come" and m.victim != null \
			and m.victim.global_position.distance_to(p.global_position) < 9.0, 60 * 120)
	check(came, "Cody comes in (%s)" % m.result())
	check_eq(m.shout_words(p), "Earl! Behind you!", "G's your warning")
	await _press(&"shout")
	check(m.did.has(&"warned_earl"), "warned (%s)" % [m.did])
	check(_chair("w").seated != earl, "Earl's up out of his chair")
	await physics_frames(100)
	check(_lines_of("earl").has("Cody? Now hold on, Cody..."), "Earl turns to him (%s)" % [_lines_of("earl")])
	check(_lines_of("cody").has("You keep out of this, mister."), "Cody's word at you (%s)" % [_lines_of("cody")])
	var shot := await wait_until(func() -> bool: return m.shots > 0, 60 * 30)
	check(shot, "and he shoots Earl all the same (%s)" % m.result())
	check(m.strikes.is_empty() and not _chair("w").loose, "no kick: Earl was on his feet (%s)" % [m.strikes])
	check(StoryState.get_fact("nolaw.warned_earl") == true, "nolaw.warned_earl")
	check(_regard_kept("warned_earl").has(&"earl") and _regard_kept("warned_earl").size() >= 3, "Earl and the room keep it (%s)" % [_regard_kept("warned_earl")])
	check(_night_news(&"warned_earl") >= 2, "it's news (%d)" % _night_news(&"warned_earl"))
	var over := await wait_until(func() -> bool: return m.done, 60 * 60)
	check(over and m.end_reason == &"done", "it plays out (%s)" % m.result())
	check(_night_news(&"sat_still") == 0, "not 'sat still'")


## Cody within your reach (`grab_m`; here wider than the south chair's 3.5 m to him): E is up and at him.
func test_going_for_cody_from_your_chair() -> void:
	var m := await _night()
	var p := _player()
	var up := await wait_until(func() -> bool: return m.state in [&"turn", &"kick", &"after_kick", &"draw", &"approach"], 60 * 120)
	check(up, "Cody's at Earl (%s)" % m.result())
	(m.data.answers as Dictionary)["grab_m"] = 5.0
	_look_at_man(m.victim)
	await physics_frames(1)
	check(m.grab_target(p) == m.victim, "in your reach (%s m)" % m.victim.global_position.distance_to(p.global_position))
	check_eq(p.seat.use(), &"grab", "E: up and at him")
	await physics_frames(40)
	check(not p.seat.seated(), "up out of your chair")
	check(p.shove.last.get("what") == &"man", "your hands on him (%s)" % [p.shove.last])
	check(m.did.has(&"grabbed_cody"), "the scene has it (%s)" % [m.did])
	check(m.scene_hold.on, "and holds on: it's answered, not broken (%s)" % m.scene_hold.report())
	await _in_codys_line(m)
	await _answered_and_played_on(m)
	check(_regard_kept("grabbed_cody").size() >= 3 and _regard_kept("shove").is_empty(), "the room keeps it as going for Cody, not a shove (%s; shove %s)" % [_regard_kept("grabbed_cody"), _regard_kept("shove")])
	check(_night_news(&"grabbed_cody") >= 2, "it's news (%d)" % _night_news(&"grabbed_cody"))
	check(_night_news(&"sat_still") == 0, "not 'sat still'")


## Cody out of your reach (3.5 m off from the south chair by the shot): E gets you up (the stranger has his
## word), you go to him, and your boot in him is answered the same.
func test_up_out_of_your_chair_and_a_boot_in_cody() -> void:
	var m := await _night()
	var p := _player()
	var up := await wait_until(func() -> bool: return m.state in [&"turn", &"kick", &"after_kick", &"draw", &"approach"], 60 * 120)
	check(up, "Cody's at Earl (%s)" % m.result())
	(m.data.answers as Dictionary)["grab_m"] = 1.0  # (he's 2.0 m off at the kick, in the data's 2.3: out of it here)
	check(m.grab_target(p) == null, "not in your reach")
	check_eq(p.seat.use(), &"broke_free", "E: you shake off his hand")
	await physics_frames(3)
	check(not p.seat.seated(), "up")
	var to := p.global_position - m.victim.global_position
	to.y = 0.0
	p.global_position = m.victim.global_position + to.normalized() * 0.85
	p.rotation.y = atan2(to.x, to.z)
	_look_at_man(m.victim)
	await physics_frames(1)
	p.shove.wants = &"kick"
	var kicked := await wait_until(func() -> bool: return m.did.has(&"grabbed_cody") or p.shove.last.get("what", &"") in [&"miss", &"cant", &"slip"], 60 * 3)
	check(kicked and m.did.has(&"grabbed_cody"), "your boot in him (%s; %s)" % [p.shove.last, m.did])
	await _answered_and_played_on(m)


## You stood in Cody's line to Earl as he's over him (#1775, Sean's A with a warning; in one file order
## Earl fell at your feet and all three balls went through your shin): "Out of the way.", and no shot
## while you're there; once you step off, he fires.
func _in_codys_line(m: NoLawMurder) -> void:
	var p := _player()
	var over := await wait_until(func() -> bool: return m.state == &"stand_over", 60 * 30)
	check(over and m.shots == 0, "Cody back over Earl, not yet fired (%s)" % m.result())
	await physics_frames(20)  # (his gun up on Earl)
	var gun := m.victim.held_gun as RevolverModel
	# You're held on his line from the first tick, through his warning too (#2146): put down between his
	# gun and Earl you're in the table and the broken chair, and your own step out of them (0.3 to 0.45 m
	# in one tick) took you off a line only 0.25 m long in one file order and not in another (where Earl
	# falls is the physics' history in the process, #1412's kind: no state to put back). So the room
	# you'd have in his line was luck; here you're in it, and a shot with you in it is the game's fault.
	# Earl's body can still settle under his gun (#1962's CI: a chair giving under him moved his head, the
	# line off you, and Cody fired, rightly), so you keep to it as it moves.
	p.set_physics_process(false)
	var aim0 := m._aim_point()
	var off_line := 0.0
	var warned := false
	for i in 60 * 8:
		off_line = maxf(off_line, await _held_on_line(m, gun))
		warned = _lines_of("cody").has("Out of the way.")
		if warned or m.shots > 0:
			break
	check(warned, "Cody: 'Out of the way.' (%s; in his way: %s; you off the line up to %.2f m)" % [_lines_of("cody"), m.in_the_way, off_line])
	check(m.in_the_way == p, "you're the one in his way (%s)" % m.in_the_way)
	for i in 60 * 2:
		off_line = maxf(off_line, await _held_on_line(m, gun))
		if m.shots > 0:
			break
	p.set_physics_process(true)
	check_eq(m.shots, 0, "he holds his fire while you're in his line (in his way: %s; Earl's head moved %.2f m; you off the line up to %.2f m; %s)" % [m.in_the_way, aim0.distance_to(m._aim_point()), off_line, m.result().get("events")])
	var off := Vector3(p.global_position.x - m.victim.global_position.x, 0.0, p.global_position.z - m.victim.global_position.z)
	var side := off.cross(Vector3.UP).normalized()
	p.global_position += side * 1.6
	p.velocity = Vector3.ZERO


## You put on Cody's line from his muzzle to Earl, three quarters of the way to Earl, for a tick (your own
## physics off: `_in_codys_line`); how far off that point you are after it (m).
func _held_on_line(m: NoLawMurder, gun: RevolverModel) -> float:
	var p := _player()
	var at := gun.muzzle.global_position.lerp(m._aim_point(), 0.75)  # (between his gun and Earl, at Earl's side)
	p.global_position = Vector3(at.x, p.global_position.y, at.z)
	p.velocity = Vector3.ZERO
	await physics_frames(1)
	return Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length()


## After your hands on him: his word and the stranger's, Earl shot all the same, and Cody doesn't turn his
## gun loose on you.
func _answered_and_played_on(m: NoLawMurder) -> void:
	var p := _player()
	await physics_frames(60 * 3)
	# (#1917: in saloon B's A2 room your boot can put him down against the open stair's foot: he has his say once he's up.)
	var answered := await wait_until(func() -> bool: return _lines_of("cody").has("Get your hands off me! Sit down, or you're next."), 60 * 10)
	check(answered, "Cody's word at you (%s)" % [_lines_of("cody")])
	check(_lines_of("stranger").has("Sit down, friend. There's nothing you can do for him."), "the stranger's (%s)" % [_lines_of("stranger")])
	# Stood where you kicked him, Earl can fall (his chair kicked out) with you in Cody's line, and he holds his fire
	# while you're there (#1775): step off it, as `_in_codys_line` does (#1954's CI: the kick's slower beat moved who
	# stood where; the rule it met is the game's, not this test's subject).
	var stepped := await wait_until(func() -> bool: return m.shots > 0 or m.in_the_way == p, 60 * 20)
	if stepped and m.in_the_way == p:
		var off := Vector3(p.global_position.x - m.victim.global_position.x, 0.0, p.global_position.z - m.victim.global_position.z)
		p.global_position += off.cross(Vector3.UP).normalized() * 1.6
		p.velocity = Vector3.ZERO
	var shot := await wait_until(func() -> bool: return m.shots > 0, 60 * 40)
	check(shot, "and Cody goes back to Earl (%s)" % m.result())
	var over := await wait_until(func() -> bool: return m.done, 60 * 60)
	check(over and m.end_reason == &"done", "it plays out (%s)" % m.result())
	check(p.wounds.physiology.alive and p.wounds.physiology.injuries() == 0, "Cody didn't turn his gun loose on you (%s)" % p.wounds.physiology.describe())
	check(StoryState.get_fact("nolaw.went_for_cody") == true, "nolaw.went_for_cody")
	# Up out of your chair to lay hands on him, you were at the table for it (#1529: "yard").
	check_eq(StoryState.get_fact("nolaw.seen_from"), "table", "seen from the table, on your feet")


## The stranger's whiskey set before you (#1284: the bar's held that night), taken up from your chair and
## thrown at Cody (E held): he answers it, the room keeps it, and he goes back to Earl.
func test_a_glass_thrown_at_cody_is_answered() -> void:
	var m := await _night()
	var p := _player()
	var set_down := await wait_until(func() -> bool: return m.drink != null, 60 * 60)
	check(set_down and m.drink.get_meta(&"served_to") == p, "his whiskey set before you (%s)" % [m.events.slice(-4)])
	if not set_down:
		m.reset()
		return
	var to := m.drink.global_position + Vector3.UP * 0.04 - p.camera.global_position
	p.add_look(Vector2(0.0, rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length())) - p.get_pitch_degrees()), false)
	await physics_frames(2)
	await _press(&"interact")
	check(p.drink.holding() and p.seat.seated(), "E sat: taken up, still sat (%s; %s)" % [p.drink.report(), p.seat.report()])
	var up := await wait_until(func() -> bool: return m.state in [&"turn", &"kick", &"after_kick", &"draw"], 60 * 120)
	check(up, "Cody's at Earl (%s)" % m.result())
	_look_at_man(m.victim)
	await physics_frames(1)
	await _press(&"interact", p.drink.throw_hold_s() + 0.15)
	check(p.drink.last == &"thrown", "E held: thrown (%s)" % p.drink.report())
	await physics_frames(30)
	check_eq(int(m.did.get(&"threw_at_cody", 0)), 1, "one throw, one answer (%s)" % [m.did])
	await physics_frames(120)
	check(_lines_of("cody").has("Throw another and I'll put one in you."), "Cody's word at you (%s)" % [_lines_of("cody")])
	check(_regard_kept("threw_at_cody").size() >= 3, "the room keeps it (%s)" % [_regard_kept("threw_at_cody")])
	check(_night_news(&"threw_at_cody") >= 2, "it's news (%d)" % _night_news(&"threw_at_cody"))
	var shot := await wait_until(func() -> bool: return m.shots > 0, 60 * 40)
	check(shot, "and he goes back to Earl (%s)" % m.result())
	m.reset()
