extends TestCase
## The evening's regulars at the cards (#1427; config/valley_folk.json, the miner's and the
## loudmouth's `card_*` blocks with their `if`; FolkDayBook.block_now): from the night after No
## Law's (Earl at the undertaker's) the miner sits south and the loudmouth in Earl's west chair,
## the drifter east as ever, and the north chair stays free for Harlan, so a game deals every
## evening. They walk there from the bar; the rancher stays at it (his sheet: "No cards"). An
## uneasy night or a Sunday keeps the loudmouth home: the miner and the drifter play on. No Law's
## night (no `nolaw.earl` yet) keeps the south and north chairs free: test_valley_folk's "two chairs free".

var _murder_was := ValleyFolk.murder_auto

var holder: Node
var valley: ValleyWorld


func before_each() -> void:
	ValleyFolk.murder_auto = false
	StoryState.wipe()
	StoryState.set_fact("nolaw.murder", "done", 1, 22.6)
	StoryState.set_fact("nolaw.morning", true, 2, 5.0)
	StoryState.set_fact("nolaw.earl", "undertaker", 2, 6.0)
	if holder != null:
		return
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func _folk() -> ValleyFolk:
	return valley.folk


func _clock() -> DayCycle:
	return valley.get_node(^"DayCycle") as DayCycle


func _chair(c: String) -> KitProp:
	return _folk().props["chair_" + c] as KitProp


func _man(id: StringName) -> HumanBody:
	return _folk().people.get(id)


## Day `d` at `h`: a jump (everyone where his day says), the folk looked at once.
## `facts` set again once the day has turned (the overnight news sets news.yesterday).
func _at(d: int, h: float, facts := {}) -> void:
	_clock().day = d
	_clock().set_time(h)
	await physics_frames(1)
	_folk()._look = 0.0
	await physics_frames(1)
	for k: String in facts:
		StoryState.set_fact(k, facts[k], d, h)
	_folk()._look = 0.0
	await physics_frames(60)


## A Tuesday, a Saturday that isn't payday... the town's day number of a kind (day 1 a Monday).
func _day_of(kind: StringName) -> int:
	for d in range(2, 60):
		if _folk().day_kind(d) == kind:
			return d
	return -1


## Who's sat at the table now (CardGame's own count).
func _sat_ids() -> Array:
	var out: Array = []
	for cw: Array in _folk().cards.sat():
		out.append(CardGame.id_of(cw[1]))
	return out


func test_after_no_law_s_night_three_men_sit_and_the_table_deals() -> void:
	var d := _day_of(&"ordinary")
	await _at(d, 21.0)
	var f := _folk()
	check(f.gone_for_good.has(&"earl"), "Earl's at the undertaker's")
	var sat := await wait_until(func() -> bool:
		return _chair("e").seated == _man(&"drifter") and _chair("s").seated == _man(&"miner") \
				and _chair("w").seated == _man(&"loudmouth"), 60 * 60)
	check(sat, "the drifter east, the miner south, the loudmouth in Earl's chair (n %s e %s s %s w %s)" % [
			_chair("n").seated, _chair("e").seated, _chair("s").seated, _chair("w").seated])
	check(_chair("n").seated == null, "the north chair free for you")
	check(f.state.get(&"rancher") == &"in" and f.post_of(f._person(&"rancher"))[0].distance_to(_man(&"rancher").global_position) < 1.0,
			"the rancher stays at the bar")
	var g := f.cards
	g.speed = 4.0
	var start := g.hands
	var dealt := await wait_until(func() -> bool: return g.hands > start, 60 * 120)
	check(dealt, "a hand played out (%s)" % g.report())
	check(g.report().seats.size() >= 3, "three men in it (%s)" % [_sat_ids()])


func test_harlan_sits_in_the_free_chair_and_plays() -> void:
	await _at(_day_of(&"ordinary"), 21.0)
	await wait_until(func() -> bool: return _chair("s").seated == _man(&"miner") and _chair("w").seated == _man(&"loudmouth"), 60 * 60)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	var ch := _chair("n")
	p.global_position = Seating.spot(ch) - ch.global_basis.z * 0.5
	p.velocity = Vector3.ZERO
	var to := ch.global_basis.z
	p.rotation.y = atan2(-to.x, -to.z)
	await physics_frames(2)
	p.seat.use()
	await physics_frames(30)
	check(p.seat.seated() and ch.seated == p, "sat in the north chair (%s)" % p.seat.report())
	var g := _folk().cards
	g.speed = 4.0
	var dealt := await wait_until(func() -> bool:
		return g.you_in() and (g._seat(CardGame.YOU).cards as Array).size() == 5, 60 * 60)
	check(dealt, "dealt in (%s)" % g.report())
	var start := g.hands
	var played := await wait_until(func() -> bool: return g.hands > start, 60 * 120)
	check(played, "a hand played with you in it (%s)" % g.report())
	check_eq(g.report().seats.size(), 4, "you and the three")
	p.seat.use()
	await physics_frames(10)


func test_they_walk_over_from_the_bar() -> void:
	# Before eight the miner's at the bar; the clock running past it, he walks to his chair: no
	# step longer than a stride (nothing teleports) till he's by it (sitting down moves him onto
	# the seat).
	await _at(_day_of(&"ordinary"), 19.97)
	var miner := _man(&"miner")
	check(miner != null and _chair("s").seated != miner, "at the bar before eight")
	var bar_at := miner.global_position
	_clock().set_time(20.01)
	var last := miner.global_position
	var most := 0.0
	var sat := false
	for i in 60 * 90:
		await physics_frames(1)
		if miner.global_position.distance_to(Seating.spot(_chair("s"))) > SitChore.REACH + 0.5:
			most = maxf(most, miner.global_position.distance_to(last))
		last = miner.global_position
		if _chair("s").seated == miner:
			sat = true
			break
	check(sat, "sat down within 90 s (%.1f m from the chair)" % miner.global_position.distance_to(Seating.spot(_chair("s"))))
	check(bar_at.distance_to(Seating.spot(_chair("s"))) > 2.0, "from the bar, not already by the table")
	check(most < 0.2, "walked: no jump (most in a frame %.2f m)" % most)


func test_an_uneasy_night_the_loudmouth_stays_home_the_game_goes_on() -> void:
	StoryState.set_fact("news.yesterday", "killing")
	var d := _day_of(&"uneasy")
	check(d > 0, "an uneasy day")
	await _at(d, 21.0, {"news.yesterday": "killing"})
	var f := _folk()
	check_eq(String(f.day_kind(f.town_day())), "uneasy", "the day's kind")
	await wait_until(func() -> bool: return _chair("s").seated == _man(&"miner") and _chair("e").seated == _man(&"drifter"), 60 * 60)
	check(_chair("w").seated == null, "Earl's chair empty: the loudmouth's home (%s)" % f.state.get(&"loudmouth"))
	check(_chair("s").seated == _man(&"miner") and _chair("e").seated == _man(&"drifter"), "the miner and the drifter at the cards")
	var g := f.cards
	g.speed = 4.0
	var start := g.hands
	check(await wait_until(func() -> bool: return g.hands > start, 60 * 120), "two men still deal (%s)" % g.report())
	StoryState.set_fact("news.yesterday", "")


func after_all() -> void:
	ValleyFolk.murder_auto = _murder_was
	StoryState.wipe()
