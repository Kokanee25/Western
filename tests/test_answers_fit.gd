extends TestCase
## Saloon B's answers fit the deed (#1677; docs/playtests/2026-12-07-saloon-small-answers.md rows 5, 6, 9, 12), in
## the valley's bar room on an ordinary evening (day 2, no murder):
## - a card chair kicked over gets the chair's answers (TownManners' rows), never the owner's glass and window
##   lines, and nobody runs for the doctor for the man tipped out of it, unhurt;
## - glass broken: one of the place's people says his glass line, one bystander at most has his say;
## - the doctor's fetched only for a man hurt (out cold, a wound that isn't a bruise or scratch), and a runner's
##   "Man shot" is a shot he knew of before he set off;
## - a drink at a surcharge: one line, the damage owed's, and the price on the prompt is what he takes.
## The bench that found them: experiments/answers/ (`ans_knock_chair`, `ans_wall`, `drink buy`).

var _murder_was := ValleyFolk.murder_auto
var holder: Node
var valley: ValleyWorld
var said: Array = []  # [who, text, frame]


func before_each() -> void:
	ValleyFolk.murder_auto = false
	said.clear()
	if not Events.spoke.is_connected(_on_spoke):
		Events.spoke.connect(_on_spoke)
	if holder != null:
		return
	StoryState.clear()
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var c := valley.get_node(^"DayCycle") as DayCycle
	c.day = 3  # an ordinary day (a Monday: day 2 is a Sunday, #1832)
	c.set_time(20.6)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(60 * 4)


func after_each() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)


func after_all() -> void:
	ValleyFolk.murder_auto = _murder_was
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _on_spoke(who: Node, text: String) -> void:
	said.append([who, text, Engine.get_physics_frames()])


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _face(p: Player, at: Vector3) -> void:
	var to := at - p.global_position
	p.rotation.y = atan2(-to.x, -to.z)


func _of(kind: StringName) -> Array:
	return said.filter(func(x: Array) -> bool: return (CivilianBrain.LINES[kind] as Array).has(String(x[1])))


func _who(x: Array) -> String:
	return String((x[0] as HumanBody).person_id) if x[0] is HumanBody else str(x[0])


func test_a_kicked_chair_gets_no_glass_lines_and_no_doctor() -> void:
	var chair := valley.folk.props.get("chair_w") as KitProp
	check(chair != null and not chair.loose, "the card table's west chair, standing")
	if chair == null:
		return
	await physics_frames(60)  # (its home noted on a look)
	var sitter := chair.seated as HumanBody
	var p := _player()
	p.global_position = chair.global_position + chair.global_basis.z.normalized() * 1.1
	p.velocity = Vector3.ZERO
	_face(p, chair.global_position)
	await physics_frames(60)
	# As PlayerShove does it: the prop knocked over, the deed's target the prop.
	Events.deed.emit(p, &"damage", chair, chair.global_position)
	chair.go_loose(Vector3.ZERO, -chair.global_basis.z * 25.0, chair.global_position + Vector3.UP * 0.6)
	await physics_frames(60 * 20)
	var wrong := _of(&"damage_mine_glass") + _of(&"damage_mine")
	check(wrong.is_empty(), "no owner's glass or window lines for a chair (%s)" % [wrong.map(func(x: Array) -> String: return _who(x) + ": " + String(x[1]))])
	check(_of(&"damage").is_empty(), "nor the bystanders' breakage lines: the chair rows answer it (%s)" % [_of(&"damage")])
	if sitter != null:
		print("  tipped out: %s, injuries %d, conscious %s" % [sitter.person_id, sitter.physiology.injuries(), sitter.physiology.is_conscious()])
	check(valley.folk.fetch.events.is_empty(), "nobody runs for the doctor (%s)" % [valley.folk.fetch.trail])
	var call_doc := TownScript.words("react.doc")
	check(not said.any(func(x: Array) -> bool: return call_doc.has(String(x[1]))), "nor cries for him")


func test_broken_glass_gets_one_owner_and_one_bystander() -> void:
	var p := _player()
	var bar := valley.folk.service.customer_spot()
	var best: StructureMember = null
	for n: Node in valley.find_children("*", "StructureMember", true, false):
		var m := n as StructureMember
		if m.kind != &"glass" or m.broken or not m.is_inside_tree():
			continue
		if best == null or m.global_position.distance_to(bar[0]) < best.global_position.distance_to(bar[0]):
			best = m
	check(best != null and best.global_position.distance_to(bar[0]) < 15.0, "a pane of saloon B's")
	if best == null:
		return
	var out := (bar[0] as Vector3) - best.global_position
	out.y = 0.0
	p.global_position = best.global_position + out.normalized() * 1.5
	p.global_position.y = (bar[0] as Vector3).y
	p.velocity = Vector3.ZERO
	_face(p, best.global_position)
	await physics_frames(30)
	var places := valley.folk.indoors.door_places().map(func(pn: StringName) -> String:
		return "%s %.1f" % [pn, Vector2(valley.folk.places.at(pn).x - best.global_position.x, valley.folk.places.at(pn).z - best.global_position.z).length()])
	print("  the pane: %s at %s; doors: %s" % [best.get_parent().name, best.global_position, places])
	var from := valley.folk.damaged.size()
	(best.get_parent() as Structure).break_member(best, -out.normalized())
	Events.noise.emit(best.global_position, 14.0, &"crash", p)
	Events.deed.emit(p, &"damage", best, best.global_position)
	await physics_frames(60 * 3)
	var mine := _of(&"damage_mine_glass")
	var bys := _of(&"damage")
	print("  owner: %s; bystanders: %s" % [mine.map(_who), bys.map(_who)])
	check(valley.folk.damaged.size() == from + 1, "one of the place's people takes it as his (%s)" % [valley.folk.damaged.slice(from)])
	check(mine.size() == 1, "one says his glass line (%s)" % [mine.map(func(x: Array) -> String: return _who(x) + ": " + String(x[1]))])
	check(_of(&"damage_mine").is_empty(), "his glass's words, not the general")
	check(bys.size() <= 1, "one bystander at most has his say (%s)" % [bys.map(func(x: Array) -> String: return _who(x) + ": " + String(x[1]))])


func test_the_doctor_only_for_a_man_hurt() -> void:
	var f := valley.folk.fetch
	var man := valley.folk.folk_man(&"rancher")
	check(man != null and not f.doctor_errand().is_empty(), "a man, and a doctor to run to")
	if man == null:
		return
	check(not FetchHelp.hurt(man) and f.errand_for(man).is_empty() and not f.wants_help(man), "no wound: no doctor, no help called")
	man.physiology.wounds += 1
	check(FetchHelp.hurt(man) and StringName(f.errand_for(man).get("to", &"")) == &"doctor" and f.wants_help(man), "a wound: the doctor")
	man.physiology.wounds -= 1
	man.physiology.wounds += 1
	man.physiology.bruises += 1
	check(not FetchHelp.hurt(man), "a bruise isn't a doctor's case")
	man.physiology.wounds -= 1
	man.physiology.bruises -= 1
	# The runner's news: a shot heard on his way isn't his man's.
	var r := (man.get_node(^"Brain") as CivilianBrain).reaction
	var now := Engine.get_physics_frames()
	r._off_frame = now - 60
	r._shot_frame = now - 30
	check(not r.shot_news(), "a shot after he set off: not 'Man shot'")
	r._shot_frame = now - 120
	check(r.shot_news(), "a shot before he set off: 'Man shot'")
	r._shot_frame = -100000
	r._off_frame = -100000


func test_a_surcharge_is_one_line_at_the_price_shown() -> void:
	var p := _player()
	var at := valley.folk.service.customer_spot()
	p.global_position = at[0]
	p.velocity = Vector3.ZERO
	_face(p, at[1])
	await physics_frames(60)
	check(valley.folk.service.at_bar(p), "at the bar")
	var m := valley.folk.manners
	m._keep(BarService.BARKEEP, TownManners.HARLAN, "wreck")
	m.holds(BarService.BARKEEP, TownManners.HARLAN, "wreck")["owed"] = 100  # (a chair broken: the wreck row's `owed`)
	var base := int((((p.drink.d.get("drinks", {}) as Dictionary).get("whiskey", {})) as Dictionary).get("cents", 0))
	check(p.drink._price(&"whiskey") == base + 100, "the prompt's price is what he takes (%d, %d)" % [p.drink._price(&"whiskey"), base + 100])
	var from := said.size()
	var o := valley.folk.service.order(p, &"whiskey")
	await physics_frames(30)
	var his := said.slice(from).filter(func(x: Array) -> bool: return x[0] is HumanBody and (x[0] as HumanBody).person_id == BarService.BARKEEP)
	check(bool(o.ok) and int(o.cents) == base + 100, "served, at %d (%s)" % [base + 100, o])
	check(TownScript.words("manners.owed").has(String(o.line)), "his word's the damage owed's (%s)" % o.line)
	check(his.size() == 1, "one line, not the price's and the surcharge's together (%s)" % [his.map(func(x: Array) -> String: return String(x[1]))])
	check(m.surcharge() == 0, "paid")
