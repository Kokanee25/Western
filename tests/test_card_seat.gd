extends TestCase
## Your seat at saloon B's card table and calling a cheat from it (#1678; the playtest of #1499 never got a
## chair: every refusal read "no free chair by you", and a shout stood faced at a card player went unanswered).
## The valley loaded, the men on the saloon's raised floor where they sit (#1726): the north chair (kept for
## you) before the table fills and after; a taken chair says who's in it; dealt in; G sat, faced at Earl,
## calls him a cheat and he answers.

var _murder_was := ValleyFolk.murder_auto
var holder: Node
var valley: ValleyWorld
var shown: Array[String] = []


func after_all() -> void:
	if holder != null:
		holder.queue_free()
	ValleyFolk.murder_auto = _murder_was
	Input.action_release(&"shout")


func _valley() -> void:
	ValleyFolk.murder_auto = false  # No Law's murder (#773) has its own tests
	if holder != null:
		return
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	_player().wounds.shown.connect(func(t: String) -> void: shown.append(t))


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _chair(k: String) -> KitProp:
	return valley.folk.props["chair_" + k] as KitProp


## Stood behind chair `k`, facing it, as the bridge's `sit k` puts you.
func _by(k: String) -> void:
	var p := _player()
	if p.seat.seated():
		p.seat.stand()
		await physics_frames(3)
	var ch := _chair(k)
	p.global_position = Seating.spot(ch) - ch.global_basis.z * 0.5
	p.velocity = Vector3.ZERO
	var to := ch.global_basis.z
	p.rotation.y = atan2(-to.x, -to.z)
	await physics_frames(2)


func test_your_chair_before_and_after_the_table_fills_and_a_cheat_called() -> void:
	await _valley()
	var p := _player()
	var g := valley.folk.cards
	var clock := valley.get_node(^"DayCycle") as DayCycle
	clock.set_time(19.5)
	await physics_frames(10)
	# Before the table fills: the north chair, the one by you, is yours. You stand on the saloon's floor
	# (raised over the land, #1726), not the ground under it.
	await _by("n")
	check(absf(p.global_position.y - _chair("n").global_position.y) < 0.05, "stood on the saloon's floor by the chair (%.2f, its %.2f)" % [p.global_position.y, _chair("n").global_position.y])
	check_eq(p.seat.why_not(_chair("n")), "", "nothing against it")
	check_eq(p.seat.use(), &"sat", "E sits you")
	check(p.seat.seated() and p.seat.chair == _chair("n"), "in the north chair, not another")
	check(shown.has("E: stand up · G: call a man a cheat"), "told G calls a cheat at the cards (%s)" % [shown])
	p.seat.stand()
	await physics_frames(3)
	check(not p.seat.seated(), "up again")
	# The evening: the men come in and sit.
	clock.set_time(21.0)
	await physics_frames(1)
	valley.folk._look = 0.0
	var filled := await wait_until(func() -> bool: return _chair("w").seated != null and _chair("e").seated != null, 60 * 40)
	check(filled, "Earl and the drifter sat (w %s, e %s)" % [_chair("w").seated, _chair("e").seated])
	g.speed = 4.0
	# A taken chair says who's in it, and E doesn't put you in another.
	await _by("w")
	var why := p.seat.why_not(_chair("w"))
	check(why.ends_with("is in it"), "the west chair's taken: \"%s\"" % why)
	check(not (p.seat.seated() and p.seat.chair == _chair("w")), "not sat in his")
	# Crawling, the floor's yours, not a chair.
	p.is_crawling = true
	check_eq(p.seat.why_not(_chair("n")), "you're down on the floor", "crawling says so")
	p.is_crawling = false
	# After the table fills: the north chair still yours, and you're dealt in.
	await _by("n")
	check_eq(p.seat.why_not(_chair("n")), "", "the north chair free after it fills")
	check_eq(p.seat.use(), &"sat", "sat after it fills")
	check(p.seat.chair == _chair("n"), "in the north chair")
	var dealt := await wait_until(func() -> bool: return g.you_in() and g.your_cards().size() == 5, 60 * 90)
	check(dealt, "dealt in (%s)" % g.report())
	# G, faced at Earl: a cheat called, and he answers it.
	var earl := _chair("w").seated as HumanBody
	check(earl != null, "Earl at the table")
	if earl == null:
		return
	var to := earl.global_position + Vector3.UP * 1.1 - p.camera.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	await physics_frames(2)
	var spoke: Array = []
	var on_spoke := func(who: Node, text: String) -> void: spoke.append([who, text])
	Events.spoke.connect(on_spoke)
	Input.action_press(&"shout")
	await physics_frames(2)
	Input.action_release(&"shout")
	await physics_frames(2)
	Events.spoke.disconnect(on_spoke)
	check_eq(String(g.last_accused.get("who", "")), String(earl.person_id), "Earl called a cheat (%s)" % [g.last_accused])
	check(String(g.last_accused.get("verb", "")) in ["cheat_true", "cheat_false"], "true or false, it's answered")
	check(spoke.any(func(s: Array) -> bool: return s[0] == earl), "Earl answers it (%s)" % [spoke])


func _tap_e() -> void:
	Input.action_press(&"interact")
	await physics_frames(1)
	Input.action_release(&"interact")
	await physics_frames(3)


## A glass set before you on the table, in view and in reach (as the saloon girl's or the barkeep's).
func _glass_before(p: Player) -> GlassProp:
	var fwd := p.get_forward()
	fwd.y = 0.0
	var at := p.global_position + fwd.normalized() * 0.45
	at.y = p.camera.global_position.y - 0.4
	var g := valley.folk.service.give_glass(at, p)
	var to := g.global_position + Vector3.UP * 0.04 - p.camera.global_position
	p.add_look(Vector2(0.0, rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length())) - p.get_pitch_degrees()), false)
	await physics_frames(3)
	return g


## Let go of your chair with Earl down (#2001: NoLawMurder._release_you; the playtest's E took up the glass
## before him, the next stood him holding it): `up_first`, E stands you: with no glass, one set before you
## (left there) and one in hand (set down). Without it, E sat takes up the glass before you (#1284).
func test_up_first_e_stands_you_over_a_glass() -> void:
	await _valley()
	var p := _player()
	for how: String in ["none", "served", "held", "ordinary"]:
		await _by("n")
		p.seat.use()
		await physics_frames(5)
		check(p.seat.seated(), "%s: sat (%s)" % [how, p.seat.why_not()])
		if not p.seat.seated():
			return
		var g: GlassProp = null
		if how != "none":
			g = await _glass_before(p)
			check(p.drink.vessel_here() == g, "%s: the glass before you's in reach" % how)
			if how == "held":
				check(p.drink.take(g), "held: taken up")
		p.seat.up_first = how != "ordinary"
		await _tap_e()
		await physics_frames(5)
		if how == "ordinary":
			check(p.seat.seated() and p.drink.holding(), "no scene's ask: E sat takes the glass up (%s)" % p.drink.report())
			p.drink.drop()
			p.seat.stand()
			await physics_frames(3)
			continue
		check(not p.seat.seated(), "%s: one E stood you up" % how)
		check(not p.seat.up_first, "%s: and it's cleared" % how)
		check(not p.drink.holding(), "%s: nothing in your hand (%s)" % [how, p.drink.report()])
		if how == "served":
			check(g != null and not g.held and p.drink.vessel != g, "served: the glass left, not taken up")
		if how == "held":
			check(p.drink.last in [&"set", &"dropped"], "held: set down (or let fall) (%s)" % p.drink.last)
		if g != null and is_instance_valid(g):
			g.queue_free()
		await physics_frames(2)
