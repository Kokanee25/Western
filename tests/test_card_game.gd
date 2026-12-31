extends TestCase
## The seated player and the card game (#766, No Law step 2; PlayerSeat, CardGame, Poker,
## config/card_game.json): E by a free chair at the saloon yard's card table sits you down, where you
## look round but can't walk or draw; the men there deal you in and play five-card draw by its
## rules; E stands you up (unless an act holds you); the chair kicked out from under you drops you
## on the floor; a shot, a man out of his chair or an act stops the game where it lies.

## No Law's murder as the file found it (#1326: put back once its tests are done).
var _murder_was := ValleyFolk.murder_auto


var holder: Node
var valley: ValleyWorld


func before_each() -> void:
	ValleyFolk.murder_auto = false  # No Law's murder (#773) has its own tests
	if holder != null:
		return
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func _game() -> CardGame:
	return valley.folk.cards


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _chair(c: String) -> KitProp:
	return valley.folk.props["chair_" + c] as KitProp


## The chair he's sat in, any in the town (Seating's chairs are KitProps with a seat).
func _seat_of(man: HumanBody) -> KitProp:
	for s: Node in get_tree().get_nodes_in_group(&"structures"):
		var kp := s as KitProp
		if kp != null and kp.seated == man and not kp.loose:
			return kp
	return null


## Nine at night, everyone in, the game at four times its pace.
func _night() -> void:
	var clock := valley.get_node(^"DayCycle") as DayCycle
	if clock.time_of_day < 20.0:
		clock.set_time(21.0)
		await physics_frames(1)
		valley.folk._look = 0.0
		await physics_frames(60)
	_game().speed = 4.0


## Stood behind chair `c`, facing the table over it.
func _behind(c: String) -> void:
	var p := _player()
	if p.seat.seated():
		p.seat.stand()
	var ch := _chair(c)
	p.global_position = Seating.spot(ch) - ch.global_basis.z * 0.5
	p.velocity = Vector3.ZERO
	var to := ch.global_basis.z
	p.rotation.y = atan2(-to.x, -to.z)
	await physics_frames(2)


func test_five_card_draw_s_hands() -> void:
	# 0 two .. 12 ace; suits spades, hearts, diamonds, clubs (13 each).
	var c := func(r: int, s: int) -> int: return s * 13 + r
	var pair_9 := [c.call(7, 0), c.call(7, 1), c.call(12, 2), c.call(3, 3), c.call(0, 0)]
	var two_pair := [c.call(11, 0), c.call(11, 1), c.call(2, 2), c.call(2, 3), c.call(5, 0)]
	var wheel := [c.call(12, 0), c.call(0, 1), c.call(1, 2), c.call(2, 3), c.call(3, 0)]
	var flush := [c.call(1, 1), c.call(4, 1), c.call(6, 1), c.call(9, 1), c.call(11, 1)]
	var boat := [c.call(8, 0), c.call(8, 1), c.call(8, 2), c.call(0, 3), c.call(0, 0)]
	var ace_high := [c.call(12, 0), c.call(10, 1), c.call(6, 2), c.call(3, 3), c.call(1, 0)]
	check_eq(Poker.name(pair_9), "a pair of nines", "a pair")
	check_eq(Poker.name(two_pair), "two pair, kings and fours", "two pair")
	check_eq(Poker.name(wheel), "a straight, five high", "the wheel")
	check_eq(Poker.name(flush), "a flush", "a flush")
	check_eq(Poker.name(boat), "a full house, tens over twos", "a full house")
	check_eq(Poker.name(ace_high), "ace high", "nothing")
	check(Poker.compare(two_pair, pair_9) > 0 and Poker.compare(flush, wheel) > 0 and Poker.compare(boat, flush) > 0, "the order of hands")
	check(Poker.compare(pair_9, ace_high) > 0 and Poker.compare(ace_high, ace_high) == 0, "a pair beats ace high; a split")
	check_eq(Poker.discards(pair_9), [2, 3, 4], "a pair keeps the pair")
	check_eq(Poker.discards(two_pair), [4], "two pair throws the odd one")
	check_eq(Poker.discards(boat), [], "a made hand stands pat")
	check_eq(Poker.discards(ace_high).size(), 3, "three at most")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var d := Poker.deck(rng)
	var seen := {}
	for x in d:
		seen[x] = true
	check(d.size() == 52 and seen.size() == 52, "a whole deck")


func test_his_hand_named_at_a_sentence_s_start_has_its_capital() -> void:
	var h := {"hand": "a full house, twos over eights"}
	check_eq(CardGame.filled("Not your hand, friend. {hand}.", h), "Not your hand, friend. A full house, twos over eights.", "after a full stop")
	check_eq(CardGame.filled("{hand}, mister.", h), "A full house, twos over eights, mister.", "first")
	check_eq(CardGame.filled("That's {hand}. Better luck.", h), "That's a full house, twos over eights. Better luck.", "within one")


func test_sat_at_the_table_at_night_dealt_in() -> void:
	await _night()
	var p := _player()
	var g := _game()
	check(g != null and g.chairs.size() == 4, "the game at the yard's table, its four chairs")
	await _behind("n")
	check(p.seat.chair_here() == _chair("n"), "the north chair's the one E would sit you in (%s)" % p.seat.report())
	# E, as the key: you sit.
	Input.action_press(&"interact")
	await physics_frames(2)
	Input.action_release(&"interact")
	await physics_frames(30)
	check(p.seat.seated(), "E sat you down (%s)" % p.seat.report())
	check(_chair("n").seated == p, "your weight's on its seat")
	check_eq(p.shove.move, &"", "E wasn't a shove")
	check(p.get_eye_height() < 1.35 and p.get_eye_height() > 1.0, "eyes at a sitting height (%.2f)" % p.get_eye_height())
	# Can't walk.
	var at := p.global_position
	Input.action_press(&"move_forward")
	Input.action_press(&"run")
	await physics_frames(40)
	Input.action_release(&"move_forward")
	Input.action_release(&"run")
	check(p.global_position.distance_to(at) < 0.02, "can't walk (moved %.3f m)" % p.global_position.distance_to(at))
	# Look round, but only so far: the view kept within the chair's turn.
	var face := atan2(-_chair("n").global_basis.z.x, -_chair("n").global_basis.z.z)
	p.add_look(Vector2(60.0, 0.0))
	check(absf(angle_difference(p.rotation.y, face)) > deg_to_rad(50.0), "you can look round")
	p.add_look(Vector2(150.0, -30.0))
	check(absf(angle_difference(p.rotation.y, face)) <= deg_to_rad(p.tuning.seat_turn_deg) + 0.01, "not right round (%.0f deg)" % rad_to_deg(angle_difference(p.rotation.y, face)))
	p.rotation.y = face
	p.add_look(Vector2(0.0, 30.0))
	# No gun.
	p.select_weapon(p.revolver())
	await physics_frames(40)
	check(not p.revolver().drawn, "the gun stays put away")
	check_eq(p.revolver().why_not(&"fire"), "you're sat at the table", "and says why")
	# Dealt in: five cards each, you among them, played to a showdown.
	var dealt := await wait_until(func() -> bool:
		return g.you_in() and (g._seat(CardGame.YOU).cards as Array).size() == 5, 60 * 40)
	check(dealt, "dealt in within 40 s (%s)" % g.report())
	var start := g.hands
	var played := await wait_until(func() -> bool: return g.hands > start, 60 * 90)  # you waited on 10 s a turn (you_wait_s)
	var r := g.report()
	check(played, "a hand played out with you in it (%s)" % r)
	check_eq(r.seats.size(), 3, "you, Earl and the drifter")
	check(r.cards_on_table >= 15, "the cards on the table (%d)" % r.cards_on_table)
	check(r.last_winner != "" and r.last_hand != "", "someone took the pot (%s with %s)" % [r.last_winner, r.last_hand])
	var chips := 0
	for s: Dictionary in r.seats:
		chips += int(s.stack)
	check_eq(chips + int(r.pot), 20 + 40 + 40, "no chip made or lost")
	# E: up, a step clear of the chair, and the game goes on without you.
	p.seat.use()
	await physics_frames(10)
	check(not p.seat.seated() and _chair("n").seated == null, "E stood you up")
	check(Vector2(p.global_position.x - Seating.spot(_chair("n")).x, p.global_position.z - Seating.spot(_chair("n")).z).length() > 0.4, "clear of the chair")
	await physics_frames(60)
	check(g.state != &"stopped", "the game goes on without you (%s)" % g.state)
	check(not g.you_in(), "you're out of the hand")


func test_the_buy_in_said_first_your_turn_waits_on_a_man_s_word_and_one_chip_s_one() -> void:
	# (#1944: the $1 said only once paid; the decision timer folded a hand while the stranger talked;
	# "Cashed 1 chips".)
	await _night()
	var p := _player()
	var g := _game()
	var shown: Array[String] = []
	var on_shown := func(t: String) -> void: shown.append(t)
	p.wounds.shown.connect(on_shown)
	p.purse.cents = 500
	await _behind("n")
	p.seat._told = false
	p.seat._told_ago = INF
	await physics_frames(5)
	check(shown.any(func(t: String) -> bool: return t.begins_with("E: sit down") and t.contains("$1.00")), "the buy-in said before you sit (%s)" % [shown])
	check_eq(p.purse.cents, 500, "nothing paid yet")
	check_eq(p.seat.use(), &"sat", "sat")
	await physics_frames(10)
	check_eq(p.purse.cents, 400, "the dollar paid as you sit")
	# Your turn, a man at the table talking: the wait stands still.
	var turn := await wait_until(func() -> bool: return g._you_turn, 60 * 90)
	check(turn, "your turn comes (%s)" % g.report())
	if turn:
		var left := g._t
		var man := _chair("w").seated as HumanBody
		check(man != null, "a man at the table")
		if man != null:
			Events.spoke.emit(man, "Don't. Not a word, not a hand off this table. Sit there and look at your cards, friend.")
			check(g.hushed(), "his line: the table hushed")
			await physics_frames(60)
			check(g._you_turn and absf(g._t - left) < 0.01, "your wait stood still while he talked (%.2f of %.2f)" % [g._t, left])
			await wait_until(func() -> bool: return not g.hushed(), 60 * 10)
			await physics_frames(10)
			check(g._t < left, "then it runs again (%.2f of %.2f)" % [g._t, left])
	# Up with one chip: one chip.
	g.stacks[CardGame.YOU] = 1
	g._turn = -1
	p.seat.stand()
	await physics_frames(10)
	check(shown.any(func(t: String) -> bool: return t.begins_with("Cashed 1 chip:")), "one chip's one (%s)" % [shown])
	p.wounds.shown.disconnect(on_shown)


func test_an_act_holds_you_in_your_seat() -> void:
	await _night()
	var p := _player()
	await _behind("s")
	check(p.seat.use() == &"sat", "sat in the south chair")
	p.seat.hold(&"act", "Sit still.")
	check_eq(p.seat.use(), &"held", "E doesn't stand you while it holds you")
	await physics_frames(5)
	check(p.seat.seated(), "still sat")
	# The crouch key pressed while sat does nothing, and leaves nothing for when you stand (the
	# playtest stood up into a crawl).
	Input.action_press(&"crouch_toggle")
	await physics_frames(2)
	Input.action_release(&"crouch_toggle")
	await physics_frames(5)
	p.seat.let_go(&"act")
	p.seat.use()
	await physics_frames(20)
	check(not p.seat.seated(), "let go, E stands you")
	check(not p.is_crawling and not p.is_crouching, "on your feet, not crawling (crouching %s, crawling %s)" % [p.is_crouching, p.is_crawling])


func test_a_man_out_of_his_chair_stops_the_hand() -> void:
	await _night()
	var g := _game()
	await wait_until(func() -> bool: return g.state in [&"bet", &"draw", &"deal"], 60 * 30)
	var earl: HumanBody = valley.folk.people[&"earl"]
	var chore: SitChore = null
	for c: RefCounted in (earl.get_node(^"Brain") as CivilianBrain).chores:
		if c is SitChore:
			chore = c
	# Up out of his chair (as he'd be sent off, or getting up to go).
	chore.wanted = false
	await physics_frames(3)
	check_eq(g.state, &"stopped", "Earl up: the hand's over")
	check_eq(g.stop_reason, &"up", "because a man's out of his chair")
	# His chore sits him back down; dealt again.
	chore.wanted = true
	var sat := await wait_until(func() -> bool: return _chair("w").seated == earl, 60 * 10)
	check(sat, "Earl sat back down")
	g.resume()
	check(g.state != &"stopped", "dealt again")


func test_a_shot_stops_the_game_and_it_deals_again() -> void:
	await _night()
	var g := _game()
	var going := await wait_until(func() -> bool: return g.state in [&"bet", &"draw", &"deal"], 60 * 30)
	check(going, "a hand going (%s)" % g.state)
	var why: Array = []
	g.interrupted.connect(func(r: StringName) -> void: why.append(r), CONNECT_ONE_SHOT)
	var cards: int = g.report().cards_on_table
	Events.shot_fired.emit(g.centre() + Vector3(8, 1, 0), Vector3.LEFT, null)
	await physics_frames(2)
	check_eq(g.state, &"stopped", "a shot near stops it")
	check_eq(why, [&"shot"], "and says why")
	check_eq(g.report().cards_on_table, cards, "the cards left where they lie")
	await physics_frames(30)
	check_eq(g.state, &"stopped", "and it stays stopped a while")
	# An act's hold keeps it stopped however calm it gets.
	g.interrupt(&"cody", true)
	g._calm = 999.0
	await physics_frames(5)
	check_eq(g.state, &"stopped", "held by an act")
	g.let_go(&"cody")
	# The shot had the men up out of their chairs (townsfolk: trouble); calm, they sit back down
	# and the cards go round again.
	var again := await wait_until(func() -> bool: return g.state != &"stopped", 60 * 120)
	check(again, "let go, it deals again once they're sat (%s; holds %s, sat %d)" % [g.state, g.holds, g.sat().size()])


## #1832: up from his chair and round the table's far side (he'd put your kicked chair back), Earl stood
## there for good: his post is in his own chair, a wall to the way-finding, so his way home was one
## straight line through the table. From there he's round it and sat again.
func test_from_across_the_table_he_gets_back_to_his_chair() -> void:
	await _night()
	var p := _player()
	if p.seat.seated():
		p.seat.stand()
	p.global_position = Seating.spot(_chair("s")) + _chair("s").global_basis.z * -4.0  # (out of his way)
	var earl: HumanBody = valley.folk.people[&"earl"]
	var ch := _chair("w")
	await wait_until(func() -> bool: return ch.seated == earl, 60 * 60)
	check(ch.seated == earl, "Earl in the west chair to start")
	var brain := earl.get_node(^"Brain") as CivilianBrain
	Seating.stand_up(earl, ch)
	earl.global_position = Seating.spot(_chair("s")) + Vector3(0.79, 0.0, -0.55)  # (between the south and east chairs)
	brain.returning = true
	brain.reroute()
	var from := earl.global_position
	var back := await wait_until(func() -> bool: return ch.seated == earl, 60 * 40)
	check(back, "back in his chair within 40 s (from %s, at %s, returning %s, held %s)" % [from.snappedf(0.01), earl.global_position.snappedf(0.01), brain.returning, brain.held])


func test_the_chair_kicked_out_from_under_you() -> void:
	await _night()
	var p := _player()
	await _behind("s")
	check(p.seat.use() == &"sat", "sat in the south chair")
	await physics_frames(10)
	var dumped: Array = []
	p.seat.dumped.connect(func(c: KitProp) -> void: dumped.append(c), CONNECT_ONE_SHOT)
	# A boot into its back legs (as a kick does, #204): the chair goes from under you.
	var ch := _chair("s")
	ch.go_loose(Vector3.ZERO, -ch.global_basis.z * 60.0)
	await physics_frames(3)
	check_eq(dumped.size(), 1, "the seat told you")
	check(not p.seat.seated(), "you're not in it")
	check(p.is_crawling, "down on the floor")
	check(p.seat.down_t > 0.0, "and still a moment")
	await physics_frames(20)
	check(p.get_eye_height() < 0.8, "eyes down by the floor (%.2f)" % p.get_eye_height())
	# Pressing on doesn't crawl you anywhere till you've come to: your own speed stays nil (where you
	# lie the chair's pieces may shift under you: that's theirs, not a crawl).
	var most := 0.0
	Input.action_press(&"move_forward")
	for i in 15:
		await physics_frames(1)
		most = maxf(most, Vector2(p.velocity.x, p.velocity.z).length())
	Input.action_release(&"move_forward")
	check(most < 0.05, "not crawling off yet (your speed at most %.3f m/s)" % most)
	check(p.seat.down_t > 0.0, "still down")
	await wait_until(func() -> bool: return p.seat.down_t <= 0.0, 120)
	var at := p.global_position
	Input.action_press(&"move_forward")
	await physics_frames(45)
	Input.action_release(&"move_forward")
	check(p.global_position.distance_to(at) > 0.08, "then you can crawl off (%.3f m)" % p.global_position.distance_to(at))


func test_his_chair_broken_he_takes_a_free_one() -> void:
	await _night()
	var p := _player()
	if p.seat.seated():
		p.seat.stand()
		await physics_frames(3)
	var earl: HumanBody = valley.folk.people[&"earl"]
	var ch := _chair("w")
	# The south chair, kicked over in the test above, is put back by whoever at the table saw you do it
	# (#1274): the drifter from his seat, or Earl, up from his (which it is goes with who's looking your
	# way, and the calendar's evening turned the drifter's head, #1832). Earl's back in his own after.
	await wait_until(func() -> bool: return ch.seated == earl, 60 * 45)
	check(ch.seated == earl, "Earl in the west chair (at %s; %s; manners %s)" % [earl.global_position.snappedf(0.01), valley.folk.report().get("earl"), valley.folk.manners.report().get("log")])
	ch.go_loose(Vector3.ZERO, ch.global_basis.z * -80.0)
	# Down with it, up again, and into a free chair near where he got up (SitChore.ANOTHER): the
	# north one at the table (the south one's broken above), or the piano corner's when he lands
	# nearer that. Which is nearer depends on how the chair throws him, and that differed with the
	# tests run before this one (#1015's shards): any free chair but his broken one is right.
	var brain := earl.get_node(^"Brain") as CivilianBrain
	var tl: Array = []
	var on_hit := func(info: Dictionary) -> void:
		tl.append("blow %s %.0fJ %s" % [info.get("segment", "?"), float(info.get("joules", 0.0)), info.get("harm", [])])
	earl.hit.connect(on_hit)
	var last := ""
	var sat := false
	# (120 s: the chair's blow bruises him, so up again he's a hurt man and goes to a door first
	# (#1125's CivilianBrain.hurt), then back. In CI's shard order main sat him at 89.2 s of the old 90;
	# #1167's town a second later.)
	for k in 60 * 120:
		await physics_frames(1)
		var st := "limp %s rising %s pose %s mood %d ok %s" % [earl.limp, earl.rising, earl.pose, brain.mood, earl.rise_ok]
		if st != last:
			last = st
			tl.append("%d %s fear %.2f at %s" % [k, st, brain.fear, earl.global_position.snappedf(0.01)])
		var now := _seat_of(earl)
		if now != null and now != ch:
			sat = true
			tl.append("sat in %s" % now.name)
			break
	earl.hit.disconnect(on_hit)
	var chore_chair := ""
	for c: RefCounted in brain.chores:
		if c is SitChore:
			chore_chair = "%s wanted %s" % [(c as SitChore).chair.name if (c as SitChore).chair and is_instance_valid((c as SitChore).chair) else "none", (c as SitChore).wanted]
	check(sat, "Earl sat in a free chair within 120 s (at %s, limp %s; '%s' can_stand %s conscious %s shock %.2f down_t %.1f still_t %.1f; n.seated %s n.loose %s; chore %s; player %s; timeline %s)" % [earl.global_position, earl.limp,
			earl.physiology.describe(), earl.physiology.can_stand(), earl.physiology.is_conscious(), earl.physiology.shock(), earl._down_t, earl._still_t, _chair("n").seated, _chair("n").loose, chore_chair, p.global_position.snappedf(0.01), tl.slice(0, 60)])


## #1184 (gate round 2, run 4): "Same game, gents." at 2, 89 and 300 s, "My deal. Ante up, boys." at
## 24, 66 and 277: the table's lines came round every few hands. None again within `same_line_s`.
func test_the_table_does_not_repeat_itself() -> void:
	var g := _game()
	var who: HumanBody = null
	for m: Node in get_tree().get_nodes_in_group(&"people"):
		if m is HumanBody and not m is Player:
			who = m
			break
	check(who != null, "a man to deal")
	var said := []
	var hook := func(by: Node, text: String) -> void:
		if by == who:
			said.append([g._clock, text])
	Events.spoke.connect(hook)
	for i in 16:
		g._clock += 30.0
		g._say(who, "shuffle", {}, true)
		g._say(who, "draw_3", {}, true)
	Events.spoke.disconnect(hook)
	var gap := float(g.data.get("same_line_s", 240.0))
	for i in said.size():
		for j in range(i + 1, said.size()):
			if said[i][1] == said[j][1]:
				check(float(said[j][0]) - float(said[i][0]) >= gap, "\"%s\" not again within %.0f s (%.0f, %.0f)" % [said[i][1], gap, said[i][0], said[j][0]])
	check(said.size() >= 8, "the table still talks (%d lines in eight minutes)" % said.size())


## #1213 (gate round 4, run 4): "Nobody? Then that's mine." four times in about twelve minutes, Earl's
## wins three and four times: a win took the stalest line once all were said. Now a win's line is
## once in `same_line_s` too, or nothing; and the table greets you when you sit, and says something
## when you're cleaned out.
func test_a_win_is_said_once_in_ten_minutes_or_not_at_all() -> void:
	var g := _game()
	var men: Array[HumanBody] = []
	for m: Node in get_tree().get_nodes_in_group(&"people"):
		if m is HumanBody and not m is Player:
			men.append(m)
	check(men.size() >= 2, "men to win")
	var said := []
	var hook := func(by: Node, text: String) -> void:
		said.append([g._clock, text])
	Events.spoke.connect(hook)
	# An evening's worth of hands: one every 30 s for an hour, each won (shown or not).
	for i in 120:
		g._clock += 30.0
		g._say(men[i % men.size()], "win" if i % 3 else "win_quiet", {"hand": "Two pair"}, true)
		g._say(men[(i + 1) % men.size()], "lose", {}, true)
	Events.spoke.disconnect(hook)
	var gap := float(g.data.get("same_line_s", 0.0))
	check(gap >= 600.0, "a line once in ten minutes at most (%.0f s)" % gap)
	var bad := 0
	for i in said.size():
		for j in range(i + 1, said.size()):
			if said[i][1] == said[j][1] and float(said[j][0]) - float(said[i][0]) < gap:
				bad += 1
	check_eq(bad, 0, "no line again within ten minutes (%d lines)" % said.size())
	# Wide enough that the table isn't mute: most of an hour's ten-minute windows hear a win.
	# (Asked by the windows since #2206, not by 40 lines: nobody hears the same words twice a day (#1426), so
	# the count went by who stood out of the room's hearing. It was 47 with a payday man still out in the
	# street after an earlier test's shot, saying his to nobody, and 38 with him back at his table.)
	var windows := {}
	for e: Array in said:
		windows[int((float(e[0]) - float(said[0][0])) / gap)] = true
	check(windows.size() >= 5, "the table talks in most of an hour's ten-minute windows (%d of 6)" % windows.size())
	check(said.size() >= 30, "and isn't mute over the hour (%d lines)" % said.size())
	# Sat down: a greeting. Cleaned out: a word.
	for kind: String in ["greet", "you_broke"]:
		var before := said.size()
		Events.spoke.connect(hook)
		g._clock += 30.0
		g._say(men[0], kind, {}, true)
		Events.spoke.disconnect(hook)
		check(said.size() == before + 1, "a line for %s" % kind)


func after_all() -> void:
	ValleyFolk.murder_auto = _murder_was


## "Watching won't win you anything, mister. Sit.", from the man who'd refused to deal you in (#2230).
func test_nobody_bids_you_sit_who_wont_play_with_you() -> void:
	await _night()
	var g := _game()
	await _behind("n")
	var iv: Dictionary = g.data.get("invite", {})
	check(await wait_until(func() -> bool: return g._watched > 0.5, 60 * 30), "stood by the table, watching")
	g.refuses = func(ids: Array) -> Array: return ids.slice(0, 1)
	g._invited_at = -INF
	g._watched = float(iv.get("after_s", 6.0)) - 0.1
	var was := g._invited_at
	await physics_frames(60 * 2)
	check(g._invited_at == was and g._watched == 0.0, "a man there won't play with you: nobody asks you to sit (watched %.1f)" % g._watched)
	g.refuses = Callable()
	check(await wait_until(func() -> bool: return g._invited_at > was, 60 * 60), "none who won't: you're asked")
