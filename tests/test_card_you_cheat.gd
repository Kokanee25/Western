extends TestCase
## Your cheat at the card table in the valley (#1483, DESIGN §2 pillar 6; CardGame `you_cheating`,
## TableCheat, ValleyFolk `refuses_you`, TownRegard `cheated`, TownNews `cards` `cheated`): the deal comes
## round to you and, the key held through it, your last card comes off the bottom; at your draw a card is
## palmed. Each man at the table and anyone near sees it only if his own Senses take it in; those who do
## answer it by who they are (a word, the hand thrown in, the pot back, called out loud, a hothead's hand
## on his gun); it's kept (regard, news) and the men who caught you won't deal you in, the next day and
## through a save.

var _murder_was := ValleyFolk.murder_auto

var holder: Node
var valley: ValleyWorld
var said: Array = []  # [who, text]
var did: Array = []  # [verb, info]
var shouts: Array = []  # [who, kind]
var _dials: Dictionary


func before_each() -> void:
	ValleyFolk.murder_auto = false
	said.clear()
	did.clear()
	shouts.clear()
	if not Events.spoke.is_connected(_on_spoke):
		Events.spoke.connect(_on_spoke)
	if not Events.shouted.is_connected(_on_shout):
		Events.shouted.connect(_on_shout)
	if holder != null:
		# Each test from a clean slate: the dials as data has them, nobody remembering a cheat.
		_game().data.you_cheat = _dials.duplicate(true)
		valley.folk.news.records.clear()
		valley.folk.news.versions = {}
		valley.folk.regard.deeds = {}
		_game()._refused = []
		_game().caught_you = {}
		return
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	_dials = (_game().data.you_cheat as Dictionary).duplicate(true)
	_game().you_did.connect(func(verb: StringName, info: Dictionary) -> void: did.append([verb, info]))


func after_each() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	if Events.shouted.is_connected(_on_shout):
		Events.shouted.disconnect(_on_shout)
	var p := _player()
	if p != null and p.cards != null:
		p.cards.force_cheat = false


func after_all() -> void:
	ValleyFolk.murder_auto = _murder_was


func _on_spoke(who: Node, text: String) -> void:
	said.append([who, text])


func _on_shout(who: Node, kind: StringName) -> void:
	shouts.append([who, kind])


func _game() -> CardGame:
	return valley.folk.cards


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _did(verb: StringName) -> Dictionary:
	for x: Array in did:
		if x[0] == verb:
			return x[1]
	return {}


## Said since `from`, a line of `kind` (the table's own words for it).
func _said(kind: String, from := 0) -> Array:
	var lines: Array = (_game().data.lines as Dictionary).get(kind, [])
	return said.slice(from).filter(func(x: Array) -> bool: return lines.has(x[1]))


## Nine at night, everyone in, the game at four times its pace, you sat at the south chair.
func _sat() -> void:
	var clock := valley.get_node(^"DayCycle") as DayCycle
	if clock.time_of_day < 20.0:
		clock.set_time(21.0)
		await physics_frames(1)
		valley.folk._look = 0.0
		await physics_frames(60)
	_game().speed = 4.0
	var p := _player()
	if p.seat.seated():
		return
	var ch := valley.folk.props["chair_s"] as KitProp
	p.global_position = Seating.spot(ch) - ch.global_basis.z * 0.5
	p.velocity = Vector3.ZERO
	var to := ch.global_basis.z
	p.rotation.y = atan2(-to.x, -to.z)
	await physics_frames(2)
	p.seat.use()
	await physics_frames(30)
	await wait_until(func() -> bool: return _game()._men().size() >= 2, 60 * 30)


## The next hand dealt by you, the key held: waits for your last card.
func _deal_yourself() -> bool:
	var g := _game()
	_player().cards.force_cheat = true
	# The man before you in the deal's order: the next deal is yours.
	var order: Array = g.sat().map(func(x: Array) -> String: return CardGame.id_of(x[1]))
	var at := order.find(CardGame.YOU)
	g.dealer_id = String(order[(at - 1 + order.size()) % order.size()]) if at >= 0 else ""
	g.state = &"idle"
	g._clear_table()
	g._start_hand()
	var n0 := g.cheats_by_you
	var ok := await wait_until(func() -> bool: return g.cheats_by_you > n0 or g.state in [&"bet", &"idle", &"stopped"], 60 * 40)
	_player().cards.force_cheat = false
	return ok and g.cheats_by_you > n0


## The dials made sure: everyone who sees you and looks at your hands catches it (`notice` high, nothing
## hidden), or nobody can (no light is enough).
func _sure_seen() -> void:
	var c: Dictionary = _game().data.you_cheat
	c.notice = 100.0
	c.look_none_deg = 179.0
	(c.forms as Dictionary).bottom.hide = 0.0
	(c.forms as Dictionary).palm.hide = 0.0


func test_your_deal_off_the_bottom_unseen_in_the_dark_and_never_by_magic() -> void:
	await _sat()
	var g := _game()
	check(g._you_seated, "sat at the table")
	(g.data.you_cheat as Dictionary).lux_none = 1e6
	(g.data.you_cheat as Dictionary).lux_full = 2e6
	var deeds_before: Dictionary = valley.folk.regard.deeds.duplicate(true)
	var recs := valley.folk.news.records.size()
	check(await _deal_yourself(), "your deal came and your last card came off the bottom (%s)" % g.report().last_cheat)
	check_eq(g.dealer_id, CardGame.YOU, "the deal's yours")
	check_eq(String(g.last_cheat.form), "bottom", "off the bottom")
	var mine: Array = g.your_cards()
	var best := -1
	for x: int in mine.slice(0, 4):
		best = maxi(best, Poker.rank(x))
	check_eq(Poker.rank(mine[4]), best, "the bottom card pairs your best (%s)" % [mine.map(func(x: int) -> String: return Poker.label(x, true))])
	check((g.last_cheat.noticed as Array).is_empty(), "nobody saw it in no light (%s)" % g.last_cheat)
	check(not _did(&"cheat").is_empty() and _did(&"cheated").is_empty(), "unseen: `cheat`, not `cheated`")
	check_eq(valley.folk.regard.deeds, deeds_before, "nobody's regard moved")
	check_eq(valley.folk.news.records.size(), recs, "no news of it")
	# Never by magic: a man whose Senses don't see you has no chance at all.
	var p := _player()
	for m: Node3D in g._onlookers():
		var b := m.get_node_or_null(^"Brain")
		var s: Senses = b.get(&"senses") as Senses if b != null else null
		if s == null or not s.sees(p):
			check_eq(float(g.last_cheat.chances.get(CardGame.id_of(m), 0.0)), 0.0, "%s doesn't see you: no chance" % m.name)


func test_seen_and_answered_by_who_he_is_kept_and_refused_through_a_save_and_the_next_day() -> void:
	await _sat()
	var g := _game()
	_sure_seen()
	var c: Dictionary = g.data.you_cheat
	var men: Array = g._men()
	check(men.size() >= 2, "two men at the table (%d)" % men.size())
	# Mild men, so the answer is a word (the dials of temper: all calm).
	for m: Node3D in men:
		(c.men as Dictionary)[CardGame.id_of(m)] = {"eye": 1.0, "temper": 0.0, "drink": 0.0}
	(c.answer as Dictionary).rungs = [0.0, -1.0, 9.0, 9.0, 9.0, 9.0]  # a word from whoever saw it
	var from := said.size()
	check(await _deal_yourself(), "dealt yourself one off the bottom")
	var noticed: Array = g.last_cheat.noticed
	check(not noticed.is_empty(), "seen by the men watching your hands in the lamplight (%s)" % g.last_cheat)
	for id: String in noticed:
		var m: Variant = g._seat_man(id)
		if m == null:
			continue
		var s: Senses = (m as Node).get_node(^"Brain").get(&"senses")
		check(s.sees(_player()), "%s saw it with his own eyes" % id)
	check_eq(g.last_cheat.answer, &"word", "a word now")
	check(not _said("cheat_word", from).is_empty(), "\"Deal them off the top.\" or its like (%s)" % [said.slice(from)])
	check(g.state not in [&"stopped"], "a word: the hand plays on (%s)" % g.state)
	var info := _did(&"cheated")
	check(not info.is_empty() and not bool(info.get("loud", true)), "seen, not called out loud")
	# Kept: his regard (as done to him), the news only the men who saw it hold.
	var catcher: HumanBody = info.get("by")
	check(catcher != null and (valley.folk.regard.deeds.get(catcher.person_id, {}) as Dictionary).has("cheated"),
			"he keeps it (%s)" % [valley.folk.regard.deeds.get(catcher.person_id if catcher else &"", {})])
	check(TownRegard.warmth(valley.folk.regard.opinions(catcher.person_id)) < 0.0, "and thinks less of you")
	var news := valley.folk.news
	var rec: Array = news.records.filter(func(r: Dictionary) -> bool: return StringName(r.get("cards", &"")) == &"cheated")
	check(not rec.is_empty(), "news: caught cheating")
	if not rec.is_empty():
		for pid: StringName in news.versions:
			if not news.version_of(pid, int(rec[-1].id)).is_empty():
				check(noticed.has(String(pid)), "only the men who saw it hold it (%s)" % pid)
	check(news.caught_cheating(catcher.person_id) >= 0, "he knows the day")
	# Through a save: the town's regard and news back, and he still won't play.
	var saved := bytes_to_var(var_to_bytes(valley.folk.save_dict())) as Dictionary
	news.records.clear()
	news.versions = {}
	valley.folk.regard.deeds = {}
	check(valley.folk.refuses_you([String(catcher.person_id)]).is_empty(), "wiped: forgotten")
	valley.folk.load_dict(saved)
	check_eq(valley.folk.refuses_you([String(catcher.person_id)]), [String(catcher.person_id)], "loaded: he won't deal you in")
	check((valley.folk.regard.deeds.get(catcher.person_id, {}) as Dictionary).has("cheated"), "loaded: his regard kept")
	# The next night: sat with him, you're refused, in his words, and not dealt in.
	var clock := valley.get_node(^"DayCycle") as DayCycle
	clock.day += 1
	Speech.settle()  # (a day on with no frame run: nobody's still mid-line from last night, #2056)
	check_eq(valley.folk.refuses_you([String(catcher.person_id)]), [String(catcher.person_id)], "the next day too")
	from = said.size()
	did.clear()
	g._refused = []
	g.state = &"idle"
	g._clear_table()
	g._start_hand()
	if g._men().has(catcher):
		check(not g.you_in(), "not dealt in with him at the table")
		check(not _said("refuse", from).is_empty(), "he says so (%s)" % [said.slice(from)])
		check(not _did(&"refused").is_empty(), "refused")
	# Long after (`refuse_days`), sat down again.
	clock.day += int(c.get("refuse_days", 3)) + 1
	check(valley.folk.refuses_you([String(catcher.person_id)]).is_empty(), "forgiven after %d days" % int(c.get("refuse_days", 3)))
	clock.day -= int(c.get("refuse_days", 3)) + 2


func test_the_ladder_in_the_room_throw_in_pot_back_called_and_a_hand_on_his_gun() -> void:
	await _sat()
	var g := _game()
	var c: Dictionary = g.data.you_cheat
	# A hand under way, the pot with something in it.
	var going := await wait_until(func() -> bool: return g.state == &"bet" and g.you_in(), 60 * 60)
	check(going, "a hand in its betting (%s)" % g.state)
	var man: HumanBody = null
	for s: Dictionary in g.seats:
		if s.id != CardGame.YOU and s.in and s.who is HumanBody:
			man = s.who
	if man == null:
		return
	var id := CardGame.id_of(man)
	# Throw in: his hand folded.
	(c.answer as Dictionary).rungs = [0.0, -2.0, -1.0, 9.0, 9.0, 9.0]
	var from := said.size()
	g._answer_cheat([man], "palm")
	check_eq(g.last_cheat.answer, &"throw_in", "his hand thrown in")
	check(not bool(g._seat(id).get("in", true)), "folded")
	check(not _said("cheat_throw", from).is_empty(), "and says why (%s)" % [said.slice(from)])
	# The pot back: everyone's own back, the hand stopped.
	await wait_until(func() -> bool: return g.state == &"bet", 60 * 60)
	var stacks_before: Dictionary = g.stacks.duplicate()
	var paid := {}
	for s: Dictionary in g.seats:
		paid[s.id] = int(s.get("paid", 0))
	(c.answer as Dictionary).rungs = [0.0, -3.0, -2.0, -1.0, 9.0, 9.0]
	from = said.size()
	g._answer_cheat([man], "bottom")
	check_eq(g.last_cheat.answer, &"pot_back", "the pot taken back")
	check_eq(g.state, &"stopped", "the hand's over")
	for k: String in paid:
		check_eq(int(g.stacks[k]), int(stacks_before[k]) + int(paid[k]), "%s has his own back" % k)
	check(not _said("cheat_pot", from).is_empty(), "said so")
	# Called out loud: a shout, the table told.
	(c.answer as Dictionary).rungs = [0.0, -4.0, -3.0, -2.0, -1.0, 9.0]
	shouts.clear()
	did.clear()
	from = said.size()
	g._answer_cheat([man], "bottom")
	check_eq(g.last_cheat.answer, &"called", "called a cheat")
	check(shouts.any(func(x: Array) -> bool: return x[0] == man and x[1] == &"cheat"), "out loud (Events.shouted cheat)")
	check(not _said("cheat_called", from).is_empty(), "\"Cheat!\" (%s)" % [said.slice(from)])
	check(bool(_did(&"cheated").get("loud", false)), "loud: the table and room know")
	for m: Node3D in g._men():
		check((valley.folk.regard.deeds.get((m as HumanBody).person_id, {}) as Dictionary).has("cheated_told") \
				or (valley.folk.regard.deeds.get((m as HumanBody).person_id, {}) as Dictionary).has("cheated"), "%s at the table keeps it" % m.name)
	# The gun: only a hothead, only with the stakes.
	(c.answer as Dictionary).rungs = [0.0, -5.0, -4.0, -3.0, -2.0, -1.0]
	(c.men as Dictionary)[id] = {"eye": 1.0, "temper": 0.2, "drink": 0.0}
	g._answer_cheat([man], "bottom")
	check_eq(g.last_cheat.answer, &"called", "a cool man: called, no gun")
	(c.men as Dictionary)[id] = {"eye": 1.0, "temper": 1.0, "drink": 0.0}
	var pot_was := g.pot
	g.pot = 20
	from = said.size()
	g._answer_cheat([man], "bottom")
	g.pot = pot_was
	check_eq(g.last_cheat.answer, &"gun", "a hothead, a big pot: his hand on his gun")
	check(not _said("cheat_gun", from).is_empty(), "\"Your hands. On the table.\" (%s)" % [said.slice(from)])
	check(g._reach.has(id + "r"), "his right hand goes to his hip")
	check(man.physiology.alive and _player().wounds != null, "nobody shot over a hand")
