class_name CardGame
extends Node3D
## The card game at a kit card table (#766, No Law step 2; data config/card_game.json; rules Poker):
## five-card draw among whoever is sat at the table, the player dealt in from the hand after he sits
## in a free chair there (PlayerSeat). A scene, not a minigame: the men shuffle, ante, deal, bet,
## draw and show by the data's rules, a line now and then (Events.spoke: their mouths, subtitles),
## their hands to the deck and the pot (HumanBody.reach_to), their eyes on the table; the cards
## (an 1880s deck, PlayingCards: a card face down is the card turned over), clay chips and silver
## dollars lie on the table. Your cards lie face down before you: you lift them to read (PlayerCards,
## first person); nobody sees them till the showdown. On your turn a nod calls or checks and a shake
## folds (HeadGesture), and PlayerCards' keys call, fold or raise by an amount within the table's
## `limit` (#1294); at the draw you choose what to throw (`you_mark`, `you_draw`: `draw.most`, one more
## keeping an ace); waited on you check, or fold to a bet. Sat, a shout calls a cheat on the man you
## face (PlayerWounds, `accuse`).
##
## The men play to their hands (#1294): each bets by his honest odds (`odds`, Poker.equity: his cards
## against hands dealt from what he can't see, spread over frames) and his nature (`natures`, `men`:
## careful, reckless, a bluffer), and has a tell a watchful player can learn (`tells`: a man who
## touches his chips when he's strong, one who stares at you when he's bluffing).
##
## Everything you do here gets an answer (#1279, DESIGN §2 pillar 6): a line from the table at once in
## words that match what they saw (your raise, your bluff shown up, a pot taken or lost, a cheat called
## true or false, you up and off), and `you_did` for the town (ValleyFolk: regard, TownNews). The table
## starts things too: a man asks you to sit if you stand watching (`invite`), and needles you after a big
## pot (`needle`).
##
## A hand in play holds its men's chairs (SceneHold, #1050: nobody else sits in a man's chair while he's
## in the hand; no cast and no breaks of its own: its own stops below end it).
## It runs till something stops it: a shot or a blast near, a man in the hand out of his chair
## (kicked, up and running), or an act's `interrupt` (No Law's next step: Cody walks up).
## Stopped, the cards stay where they lie and the pot rides; it deals again once it's been calm
## `resume_after_s` with two or more sat, unless an act `hold`s it.

signal interrupted(reason: StringName)
signal hand_done(winner: String, pot: int, hand: String)

## Asked as a hand ends (#1293, Overheard.table_break): the seconds the next deal should wait while
## the men at the table talk (0: none). The table's own talk between hands, not a second one.
var between_talk := Callable()
## You did `verb` at the table (#1279): sit, up, call, fold, raise, won_pot, lost_pot, bluff_called,
## cheat_true, cheat_false. `info`: the table's men (`men`), and the verb's own (`pot`, `bluff`, `ahead`,
## `accused`). ValleyFolk makes it regard and news. #1483, your own cheat: `cheat` (nobody saw it: `men` empty)
## and `cheated` (seen: `men` the men who saw it, `answer` the hardest answer (TableCheat.ANSWERS), `by` the
## man who gave it, `loud` called out loud so the whole table (`table`) and the room know, `form`, `pot`).
signal you_did(verb: StringName, info: Dictionary)

## Your cheat (#1483; data `you_cheat`, rules TableCheat): held through your deal (the key, PlayerCards;
## a test or the bridge sets it), your last card comes off the bottom; held as you draw, one card you're
## dealt is swapped for one palmed that pairs your best. Seen only by a man whose eyes take it in.
var you_cheating := false
## How the town has you (ValleyFolk sets it; a bare table has none): a man's warmth softens his answer.
var regard: TownRegard
## Asked as you sit and as a hand starts (#1483, ValleyFolk): the ids of the men sat here who won't play
## with you (they caught you cheating lately).
var refuses := Callable()
## Your cheats, and the last one: {form, hand, chances (id -> 0..1), noticed [ids], rungs (id -> rung),
## answer, by}.
var cheats_by_you := 0
var last_cheat := {}
## id -> times he's caught you (this game; the town keeps it through TownRegard and TownNews).
var caught_you := {}
var _you_cheat_hand := -1
var _glare := {}  # id -> until (s): his eyes held on you (a hard look)
var _refused := []  # the men refusing you as this hand started

const DATA := "res://config/card_game.json"
const YOU := "you"
const CHIP_H := PlayingCards.CHIP_H
const CHIP_COLOURS := PlayingCards.CHIP_COLOURS
const STACK_MAX := 20
## Past this (m) the cards and chips aren't drawn.
const SEEN_FROM := 40.0

var data: Dictionary
var table: KitProp
## The chairs round the table in the order the cards go round.
var chairs: Array[KitProp] = []
var rng := RandomNumberGenerator.new()
## Game seconds a second (tests, the bench).
var speed := 1.0
## &"idle" (not two sat), &"shuffle", &"ante", &"deal", &"bet", &"draw", &"showdown", &"between",
## &"stopped".
var state := &"idle"
var stop_reason := &""
## What the table last put on your screen (`_prompt`).
var _prompted := ""
## Whoever's keeping it stopped (an act): reason -> true.
var holds := {}
var hands := 0
var wins := {}
var cheated := 0
var stacks := {}
## This hand's players, in the order the cards go: {id, who, chair, cards, in, put, cards_at}.
var seats: Array[Dictionary] = []
var deck: Array[int] = []
var pot := 0
var dealer_id := ""
var betting_round := 0
var last_winner := ""
var last_hand := ""
## What each did last: id -> "check", "bet", "call", "raise", "fold", "draw 2"...
var last_move := {}
## The men's honest odds this hand (#1294): id -> {share (of the pot, 0..1), opp (against how many),
## round}, worked out a few deals a frame (`odds.per_frame`) after the deal and after the draw.
var odds := {}
## Each man's silver dollars beside his chips (his money off the table: a rebuy spends `coins.rebuy`).
var coins := {}
## Your cards lifted to read (PlayerCards): off the table, in your hand.
var lifted := false
## Your draw: waiting on you (`you_drawing`), the slots you've marked to throw.
var you_drawing := false
var you_marks: Array[int] = []
## What a raise of yours adds (1 .. the round's `limit`).
var you_amount := 1

var _t := 0.0
var _calm := 0.0
var _clock := 0.0
var _turn := -1
var _round_bet := 0
var _raises := 0
var _acted := {}
var _deal_q: Array = []
var _draw_i := -1
var _said := {}
## Each line (its words as picked, slots unfilled) -> when the table last said it (#1184).
var _line_at := {}
var _gesture := HeadGesture.new()
var _you_turn := false
var _you_told := false
## Another's line at the table (not the game's own talk: the stranger's, #1944) still being said till
## this clock: your turn's wait stands still and its prompt waits.
var _hush_until := -INF
var _own_say := false
var _you_warned := false  # the last seconds of your turn said (#773's playtest: a late nod folded unwarned)
var _reach := {}  # id -> [side, point, until]
var _odds_q: Array = []  # [id, round, he_draws, opp, won, n, rest]
var _bluffing := {}  # id -> true: he bet or raised this hand on less than his share
var _tell_at := {}  # id -> when he may show his tell next
## Tells shown (a hand to his chips), for the bench and the tests.
var tells_shown := 0
var _you_seated := false
var _broke_told := false
var _mucked := 0
# What you've done this hand and this sitting (#1279).
var _you_bluffing := false  # raised on a hand under call_at
var _cheat_hand := -1  # the hand (`hands` then) the cheat last dealt himself from the bottom
var _came_with := 0  # your stack when you sat down
var _bought := false  # your stake bought from your purse this sitting (#1292)
var _needle := false  # a big pot taken: the next hand starts with a word at you
var _watched := 0.0  # you stood by the table, not sat (s)
var _invited_at := -INF
var _accused_at := -INF
## The last cheat you called (#1678): {who, verb: cheat_true|cheat_false, hand, at (the game clock)}; {} none yet.
var last_accused := {}

# What's drawn: every card on the table, the chips, the flights.
var _cards: Array[Dictionary] = []  # {c, from, to, t, up, label}
var _chip_flights: Array[Dictionary] = []  # {from, to, t, colour}
var _pot_flying := 0
var _card_mm: MultiMeshInstance3D
var _chip_mm: MultiMeshInstance3D
var _coin_mm: MultiMeshInstance3D
var _dirty := true
var _centre := Vector3.ZERO
var _centre_at := -1.0
var _top := -1.0
## The hand's hold on its chairs (SceneHold), on while a hand plays.
var seat_hold: SceneHold


func _init() -> void:
	name = "CardGame"


func _ready() -> void:
	add_to_group(&"card_game")
	if data.is_empty():
		data = data_file().duplicate(true)
	_card_mm = _multimesh("Cards", PlayingCards.card_mesh(), true, false)
	_chip_mm = _multimesh("Chips", PlayingCards.chip_mesh())
	_coin_mm = _multimesh("Coins", PlayingCards.coin_mesh(), false, false)
	Events.shot_fired.connect(_on_shot)
	Events.exploded.connect(_on_blast)
	Events.shouted.connect(_on_shouted)
	Events.spoke.connect(_on_spoke)


func _exit_tree() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	if Events.shot_fired.is_connected(_on_shot):
		Events.shot_fired.disconnect(_on_shot)
	if Events.exploded.is_connected(_on_blast):
		Events.exploded.disconnect(_on_blast)
	if Events.shouted.is_connected(_on_shouted):
		Events.shouted.disconnect(_on_shouted)


## A man's line by the table, not the game's own (#1944: the poker timer folded a hand while the stranger
## talked): your turn waits till it's said.
func _on_spoke(speaker: Node, text: String) -> void:
	if _own_say or not speaker is HumanBody or speaker.is_in_group(&"player") or not is_inside_tree():
		return
	if (speaker as Node3D).global_position.distance_to(centre()) > float(data.get("hold_m", 2.5)) + 1.5:
		return
	_hush_until = maxf(_hush_until, _clock + FaceSpeech.subtitle_seconds(text) * speed)  # (the table's clock runs at `speed`)


## Is a man by the table still saying his piece (your turn's wait stands still)?
func hushed() -> bool:
	return _clock < _hush_until


## The game's data (config/card_game.json), read once (PlayerCards' dials are in it too).
static func data_file() -> Dictionary:
	if _file.is_empty():
		_file = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return _file


static var _file := {}


func _beat(k: String) -> float:
	return float((data.get("beats", {}) as Dictionary).get(k, 1.0))


func _play(k: String) -> float:
	return float((data.get("play", {}) as Dictionary).get(k, 0.5))


func _place(k: String) -> float:
	return float((data.get("place", {}) as Dictionary).get(k, 0.3))


## The most a bet or a raise adds this round (#1294: the table's limit, `limit` [before, after the draw]).
func limit() -> int:
	var l: Array = data.get("limit", data.get("bets", [1, 2]))
	return maxi(int(l[mini(betting_round, l.size() - 1)]), 1)


func _draw_rule(k: String, dflt: Variant) -> Variant:
	return (data.get("draw", {}) as Dictionary).get(k, dflt)


## A man's nature at the table (#1294; `men`, `natures`): his betting's numbers, his tell.
func nature_of(id: String) -> Dictionary:
	var man: Dictionary = (data.get("men", {}) as Dictionary).get(id, {})
	var n: Dictionary = (data.get("natures", {}) as Dictionary).get(String(man.get("nature", data.get("nature", "careful"))), {})
	var out := n.duplicate()
	out["name"] = String(man.get("nature", data.get("nature", "careful")))
	out["tell"] = String(man.get("tell", ""))
	return out


# --- Who's at the table --------------------------------------------------------------------------

## Who's in `chair` and fit to play: a conscious man on his feet's worth, or the player.
func _sitter(chair: KitProp) -> Node3D:
	if chair == null or not is_instance_valid(chair) or chair.loose:
		return null
	var who := chair.seated
	if who == null or not is_instance_valid(who):
		return null
	if who is HumanBody:
		var man := who as HumanBody
		return man if not man.limp and man.physiology.alive and man.physiology.is_conscious() else null
	return who if who.is_in_group(&"player") else null


static func id_of(who: Node3D) -> String:
	return String((who as HumanBody).person_id) if who is HumanBody else YOU


## Everyone sat and fit, in the chairs' order: [[chair, who], ...].
func sat() -> Array:
	var out := []
	for c in chairs:
		var who := _sitter(c)
		if who != null:
			out.append([c, who])
	return out


func _seat(id: String) -> Dictionary:
	for s in seats:
		if s.id == id:
			return s
	return {}


func _in_hand() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in seats:
		if s.in:
			out.append(s)
	return out


func you_in() -> bool:
	var s := _seat(YOU)
	return not s.is_empty() and s.in


# --- Where things lie ------------------------------------------------------------------------------

## The middle of the table's top (read again every second: a kicked table moves).
func centre() -> Vector3:
	if _centre_at < 0.0 or _clock - _centre_at > 1.0 or _clock < _centre_at:
		_centre_at = _clock
		if _top < 0.0 and table:
			_top = PropKit.bounds(table.definition).end.y
		_centre = table.global_transform * Vector3(0.0, _top, 0.0) if table else global_position
	return _centre


## Flat from the table's middle toward his chair.
func _dir(chair: KitProp) -> Vector3:
	var d := chair.global_position - centre()
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3.FORWARD


func _card_at(chair: KitProp, slot: int, layer := 0) -> Transform3D:
	var d := _dir(chair)
	var across := d.cross(Vector3.UP)
	var at := centre() + d * _place("cards_in") + across * (float(slot) - 2.0) * _place("card_gap") + Vector3.UP * (0.0008 + layer * 0.0013)
	return Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), at)


func _deck_at() -> Transform3D:
	var s := _seat(dealer_id)
	var chair: KitProp = s.chair if not s.is_empty() else (chairs[0] if not chairs.is_empty() else null)
	var d := _dir(chair) if chair else Vector3.FORWARD
	var at := centre() + d * _place("deck_in") + d.cross(Vector3.UP) * -0.12 + Vector3.UP * 0.006
	return Transform3D(Basis(Vector3.UP, atan2(d.x, d.z) + 0.3), at)


func _muck_at(n: int) -> Transform3D:
	var at := centre() + Vector3(-0.1, 0.0008 + n * 0.0013, 0.08)
	return Transform3D(Basis(Vector3.UP, 0.7 + n * 0.37), at)


func _chips_at(chair: KitProp) -> Vector3:
	var d := _dir(chair)
	return centre() + d * _place("chips_in") + d.cross(Vector3.UP) * _place("chips_side")


func _pot_at() -> Vector3:
	var off: Array = (data.get("place", {}) as Dictionary).get("pot_off", [0.0, 0.0])
	return centre() + Vector3(float(off[0]), 0.0, float(off[1]))


# --- The game ----------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if table == null or not is_instance_valid(table):
		return
	var t := Prof.start()
	var dt := delta * speed
	step(dt)
	_work_odds()
	_animate(dt)
	_act()
	Prof.stop(&"card_game", t)


## Stop the hand where it is (an act: a man walks up; `hold` too to keep it stopped).
func interrupt(reason: StringName, hold_it := false) -> void:
	if hold_it:
		holds[reason] = true
	if state == &"stopped":
		return
	stop_reason = reason
	state = &"stopped"
	_let_seats_go()
	_calm = 0.0
	_you_turn = false
	_unsay_turn()
	_reach.clear()
	interrupted.emit(reason)


func hold(reason: StringName) -> void:
	holds[reason] = true


func let_go(reason: StringName) -> void:
	holds.erase(reason)


## Deal again now (an act's, or the tests'): the old hand gathered, the pot riding.
func resume() -> void:
	holds.clear()
	if state == &"stopped" or state == &"idle":
		_clear_table()
		_start_hand()


func _on_shot(origin: Vector3, _dir_v: Vector3, _shooter: Node) -> void:
	if state not in [&"idle", &"stopped"] and table and origin.distance_to(centre()) <= float(data.stop_on.shot_m):
		interrupt(&"shot")
	_calm = 0.0


func _on_blast(at: Vector3, _kg: float) -> void:
	if state not in [&"idle", &"stopped"] and table and at.distance_to(centre()) <= float(data.stop_on.blast_m):
		interrupt(&"blast")
	_calm = 0.0


func step(dt: float) -> void:
	_clock += dt
	_watch_you()
	_invite(dt)
	if state == &"stopped" or state == &"idle":
		_calm += dt
		var wait := float(data.get("resume_after_s", 25.0)) if state == &"stopped" else 1.0
		if holds.is_empty() and _calm >= wait and sat().size() >= 2:
			_clear_table()
			_start_hand()
		return
	# A man of the hand gone from the world (out of town at the end of his hours): it's over, and
	# he's no longer at the table.
	if seats.any(func(x: Dictionary) -> bool: return not is_instance_valid(x.who)):
		seats = seats.filter(func(x: Dictionary) -> bool: return is_instance_valid(x.who))
		_turn = -1
		interrupt(&"up")
		return
	# A man in the hand out of his chair (kicked from under him, up and off): the hand's over. You
	# standing up only folds you.
	for s in seats:
		if s.id != YOU and s.chair.seated != s.who:
			interrupt(&"up")
			return
		if s.id == YOU and s.in and _sitter(s.chair) != s.who:
			_fold(s, false)
	if not (state == &"bet" and _you_turn and hushed()):
		_t -= dt
	match state:
		&"shuffle":
			if _t <= 0.0:
				_ante()
		&"ante":
			if _t <= 0.0:
				_begin_deal()
		&"deal":
			_deal_step()
		&"bet":
			_bet_step(dt)
		&"draw":
			_draw_step()
		&"showdown":
			if _t <= 0.0:
				state = &"between"
				_t = _beat("between_s")
				# (Not with a man sat down and waiting to be dealt in, you included: the next hand is his.)
				if between_talk.is_valid() and not _you_turn and sat().size() == seats.size():
					_t += float(between_talk.call())
		&"between":
			if _t <= 0.0:
				_clear_table()
				_start_hand()


## You sat down or got up at this table: what to tell you.
func _watch_you() -> void:
	var now := false
	for c in chairs:
		if c and is_instance_valid(c) and c.seated != null and c.seated.is_in_group(&"player"):
			now = true
	if now and not _you_seated and state not in [&"idle", &"stopped", &"between", &"shuffle"]:
		_prompt(String(data.you.next_hand), 2.5)
	if now and not _you_seated:
		_buy_in()
		if not _refusing():  # (#1483: the men who caught you cheating say so instead)
			_say(_a_man(), "greet", {}, true)  # (#1213: nobody greeted you at the table)
		_came_with = int(stacks.get(YOU, (data.get("stack", {}) as Dictionary).get("you", 0)))
		_watched = 0.0
		you_did.emit(&"sit", {"men": _men()})
	elif not now and _you_seated:
		# Up and off (#1279): a word after you, ahead of the table or not.
		var ahead := int(stacks.get(YOU, _came_with)) > _came_with
		if holds.is_empty():  # (not with the game held by an act: #1284, up against Cody, not off with your winnings)
			_say(_a_man(), "you_up_ahead" if ahead else "you_up", {}, true)
			you_did.emit(&"up", {"men": _men(), "ahead": ahead})
		_cash_out()
		_refused = []
	_you_seated = now


## Your stake (#1292): `stack.you` chips bought from your purse at `chip_cents` (config/drink.json) a chip,
## as many as you can pay for (what you'd kept at the table first); without a purse (a test's table, the old
## town) the table's own `stack.you`.
func _buy_in() -> void:
	var p := get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null
	if p == null or p.purse == null or _bought:
		return
	_bought = true
	_broke_told = false
	var chip := maxi(int(PlayerPurse.data().get("chip_cents", 5)), 1)
	var have := int(stacks.get(YOU, 0))
	var want := maxi(int((data.get("stack", {}) as Dictionary).get("you", 20)) - have, 0)
	var n := mini(want, floori(p.purse.cents / float(chip)))
	if n > 0 and p.purse.pay(n * chip, &"chips"):
		p.purse.say_paid(n * chip, "%d chips" % n)
	stacks[YOU] = have + maxi(n, 0)


## What sitting down here would cost you now (#1944: the $1 wasn't said till it was paid): the chips
## `_buy_in` would buy, in cents (0: none to buy, or no purse).
func buy_in_cents(p: Player) -> int:
	if p == null or p.purse == null or _bought:
		return 0
	var chip := maxi(int(PlayerPurse.data().get("chip_cents", 5)), 1)
	var want := maxi(int((data.get("stack", {}) as Dictionary).get("you", 20)) - int(stacks.get(YOU, 0)), 0)
	return mini(want, floori(p.purse.cents / float(chip))) * chip


## Up from the table (#1292): your chips cashed back into your purse.
func _cash_out() -> void:
	var p := get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null
	if p == null or p.purse == null or not _bought:
		return
	_bought = false
	var n := int(stacks.get(YOU, 0))
	var chip := maxi(int(PlayerPurse.data().get("chip_cents", 5)), 1)
	if n > 0:
		p.purse.take(n * chip, &"chips")
		if p.wounds:
			p.wounds.say("Cashed %d chip%s: %s (%s on you)" % [n, "" if n == 1 else "s", PlayerPurse.money(n * chip), PlayerPurse.money(p.purse.cents)], 2.5)
	stacks[YOU] = 0


## The men sat at the table (not you).
func _men() -> Array:
	return sat().filter(func(x: Array) -> bool: return id_of(x[1]) != YOU).map(func(x: Array) -> Node3D: return x[1])


## You standing by the table watching, a chair free and a game on (#1279: the table starts things with
## you): after `invite.after_s` within `invite.m` of it, a man asks you to sit; once each `invite.gap_s`.
func _invite(dt: float) -> void:
	var iv: Dictionary = data.get("invite", {})
	if _you_seated or iv.is_empty() or state in [&"idle", &"stopped"] or not is_inside_tree():
		_watched = 0.0
		return
	var p := get_tree().get_first_node_in_group(&"player") as Node3D
	if p == null or p.global_position.distance_to(centre()) > float(iv.get("m", 2.6)) \
			or not chairs.any(func(c: KitProp) -> bool: return c != null and is_instance_valid(c) and c.seated == null and not c.loose):
		_watched = 0.0
		return
	if refuses.is_valid() and not (refuses.call(_men().map(func(m: Node3D) -> String: return id_of(m))) as Array).is_empty():
		_watched = 0.0
		return  # (a man here won't play with you: nobody bids you sit, #2230)
	_watched += dt
	if _watched >= float(iv.get("after_s", 6.0)) and _clock - _invited_at >= float(iv.get("gap_s", 240.0)):
		_invited_at = _clock
		_say(_a_man(), "invite", {}, true)


## The hand's chairs held while it plays (the men in them keep them; nobody else sits down in one).
func _hold_seats() -> void:
	_let_seats_go()
	var cs: Array = seats.map(func(x: Dictionary) -> KitProp: return x.chair)
	seat_hold = SceneHold.claim(self, {"label": &"card_game", "chairs": cs, "centre": centre(),
			"radius": float(data.get("hold_m", 2.5)), "breaks": [], "keep_armed": false})


func _let_seats_go() -> void:
	if seat_hold != null and is_instance_valid(seat_hold):
		seat_hold.release()
		seat_hold.queue_free()
	seat_hold = null


func _start_hand() -> void:
	_let_seats_go()
	var who := sat()
	seats.clear()
	last_move.clear()
	if who.size() < 2:
		state = &"idle"
		_calm = 0.0
		return
	var ante := int(data.get("ante", 1))
	for x in who:
		var id := id_of(x[1])
		if not stacks.has(id):
			stacks[id] = int(data.stack.you if id == YOU else data.stack.men)
		if id != YOU and not coins.has(id):
			coins[id] = int((data.get("coins", {}) as Dictionary).get("men", 6))
		if id != YOU and int(stacks[id]) < int(data.get("rebuy_below", 3)):
			stacks[id] = int(stacks[id]) + int(data.stack.men)
			coins[id] = maxi(int(coins[id]) - int((data.get("coins", {}) as Dictionary).get("rebuy", 2)), 0)
			_say(x[1], "rebuy")
		if id == YOU and _refusing():
			continue
		if id == YOU and not _bought:
			_buy_in()
		if id == YOU and int(stacks[id]) < ante:
			if not _broke_told:
				_broke_told = true
				_prompt(String(data.you.broke), 3.0)
				_say(_a_man(), "you_broke", {}, true)  # (#1213: nothing was said when you went bust)
			continue
		seats.append({"id": id, "who": x[1], "chair": x[0], "cards": [], "in": true, "put": 0})
	if seats.size() < 2 or seats.filter(func(s: Dictionary) -> bool: return s.id != YOU).is_empty():
		seats.clear()
		state = &"idle"
		_calm = 0.0
		return
	# The deal goes round the table: the men, and you too (#1483: your deal is where you can cheat;
	# `you_cheat.you_deal`).
	var men := seats.filter(func(s: Dictionary) -> bool: return s.id != YOU or bool(_cheat_d().get("you_deal", true)))
	var at := -1
	for i in men.size():
		if men[i].id == dealer_id:
			at = i
	dealer_id = men[(at + 1) % men.size()].id
	deck = Poker.deck(rng)
	state = &"shuffle"
	_hold_seats()
	_t = _beat("shuffle_s")
	_you_bluffing = false
	odds.clear()
	_odds_q.clear()
	_bluffing.clear()
	_tell_at.clear()
	you_drawing = false
	you_marks.clear()
	you_amount = 1
	if _needle and you_in():
		# A big pot of theirs in front of you (#1279): the hand starts with a word at it.
		_needle = false
		_say(_a_man(), "needle", {}, true)
	elif dealer_id == YOU:
		_prompt(String(data.you.get("your_deal", "Your deal")), 3.0)
		_say(_next_man(), "your_deal", {}, true)
	else:
		_say(_seat(dealer_id).who, "shuffle", {}, true)
	_reach_for(dealer_id, "r", _deck_at().origin, _t)
	_reach_for(dealer_id, "l", _deck_at().origin + Vector3.UP * 0.02, _t)
	_dirty = true


func _ante() -> void:
	var ante := int(data.get("ante", 1))
	for s in seats:
		_put(s, ante)
	state = &"ante"
	_t = _beat("ante_s")


## Seats from the dealer's left round to the dealer.
func _from_dealer() -> Array[Dictionary]:
	var d := 0
	for i in seats.size():
		if seats[i].id == dealer_id:
			d = i
	var out: Array[Dictionary] = []
	for k in seats.size():
		out.append(seats[(d + 1 + k) % seats.size()])
	return out


func _begin_deal() -> void:
	_deal_q.clear()
	for k in 5:
		for s in _from_dealer():
			_deal_q.append([s, k])
	state = &"deal"
	_t = 0.0


func _deal_step() -> void:
	if _t > 0.0:
		return
	if _deal_q.is_empty():
		var you := _seat(YOU)
		if not you.is_empty():
			_prompt(String(data.you.dealt).replace("{hand}", Poker.name(you.cards)), 3.0)
		_begin_round(0)
		return
	var job: Array = _deal_q.pop_front()
	var s: Dictionary = job[0]
	var c: int = deck.pop_back()
	# The cheat dealing himself his last card: from the bottom, one that pairs his best (No Law: the
	# card player Cody believes has been cheating).
	var cheat: Dictionary = data.get("cheat", {})
	if int(job[1]) == 4 and s.id == dealer_id and s.id == String(cheat.get("who", "")) and rng.randf() < float(cheat.get("odds", 0.0)):
		var to := _pairing(s.cards, c)
		if to != c:
			c = to
			cheated += 1
			_cheat_hand = hands
	# Yours (#1483): the key held through your deal, your last card off the bottom.
	var yours: bool = int(job[1]) == 4 and s.id == YOU and dealer_id == YOU and you_cheating
	if yours:
		c = _pairing(s.cards, c)
	s.cards.append(c)
	_add_card(c, _deck_at(), _card_at(s.chair, int(job[1])), false)
	_reach_for(dealer_id, "r", _card_at(s.chair, int(job[1])).origin.lerp(_deck_at().origin, 0.5), _beat("deal_every_s") * 1.5)
	_t = _beat("deal_every_s")
	if yours:
		_you_cheated("bottom")


## A card from the deck (the bottom's, as a cheat deals it) that pairs the best of `cards`, put in
## place of `c` (which goes back under); `c` itself if there's none.
func _pairing(cards: Array, c: int) -> int:
	var best := -1
	for x: int in cards:
		best = maxi(best, Poker.rank(x))
	for i in deck.size():
		if Poker.rank(deck[i]) == best:
			var to := deck[i]
			deck.push_back(c)
			deck.remove_at(i)
			return to
	return c


func _begin_round(n: int) -> void:
	betting_round = n
	_round_bet = 0
	_raises = 0
	_acted.clear()
	you_amount = clampi(you_amount, 1, limit())
	for s in seats:
		s.put = 0
	# Each man works out his odds: before the draw with his draw to come, after it on what he holds.
	for s in _from_dealer():
		if s.in and s.id != YOU:
			_queue_odds(s, n == 0)
	state = &"bet"
	_turn = -1
	_next_turn()


## The next man in the hand who's still to act (round from the dealer's left), or end the round.
func _next_turn() -> void:
	var order := _from_dealer()
	if _in_hand().size() <= 1:
		_showdown()
		return
	var start := 0
	if _turn >= 0:
		for i in order.size():
			if order[i].id == seats[_turn].id:
				start = i + 1
	for k in order.size():
		var s: Dictionary = order[(start + k) % order.size()]
		if s.in and (not _acted.has(s.id) or int(s.put) < _round_bet) and int(stacks[s.id]) > 0:
			_turn = seats.find(s)
			_t = rng.randf_range(float(data.beats.think_s[0]), float(data.beats.think_s[1]))
			if s.id == YOU:
				_you_turn = true
				_you_told = false
				_you_warned = false
				_gesture = HeadGesture.new()
				_t = _beat("you_wait_s")
			return
	# Everyone's acted and level.
	_turn = -1
	if betting_round == 0:
		state = &"draw"
		_draw_i = -1
		_t = 0.0
	else:
		_showdown()


func _bet_step(dt: float) -> void:
	if _turn < 0 or _turn >= seats.size():
		_next_turn()
		return
	var s: Dictionary = seats[_turn]
	var to_call := _round_bet - int(s.put)
	if s.id == YOU:
		if not _you_told and hushed():
			return  # (his line has the room first: your turn's told after it)
		if not _you_told:
			_you_told = true
			# What it costs and what you've got: the playtest couldn't tell the stakes.
			var t := String(data.you.turn if to_call > 0 else data.you.turn_check).replace("{call}", str(to_call)).replace("{raise}", str(you_amount))
			_prompt(t + String(data.you.stakes).replace("{pot}", str(pot)).replace("{stack}", str(stacks.get(YOU, 0))), _beat("you_wait_s"))
			var asker := _seat(dealer_id)
			if not asker.is_empty() and asker.id != YOU:
				_say(asker.who, "your_turn")
		var p := s.who as Player
		var g := _gesture.feed(rad_to_deg(p.rotation.y), p.get_pitch_degrees(), dt) if p else &""
		if g == &"shake":
			you_fold()
			return
		elif g == &"nod":
			you_call()
			return
		elif _t <= 0.0 and to_call <= 0:
			_you_turn = false
			_call(s)
			_prompt(String(data.you.you_check), 1.5)
		elif _t <= 3.0 and to_call > 0 and not _you_warned:
			_you_warned = true
			_prompt(String(data.you.get("hurry", "Nod to call, shake to fold: 3 s")), 3.0)
			return  # still your turn
		elif _t <= 0.0:
			# Waited on with a bet to you: you're out of it (it doesn't spend your money for you).
			_you_turn = false
			_fold(s, false)
			_prompt(String(data.you.you_fold), 1.5)
		else:
			return
		_next_turn()
		return
	if _t > 0.0 or not odds.has(s.id) or int(odds[s.id].get("round", -1)) != betting_round:
		return  # thinking (his odds a few deals a frame: `_work_odds`)
	var opp := _in_hand().size() - 1
	var can_raise := _raises < int(data.get("max_raises", 2)) and int(stacks[s.id]) > to_call
	var d := decide(nature_of(s.id), share_now(s.id, opp), opp, to_call, pot, can_raise, limit(), rng)
	match String(d.move):
		"bet", "raise":
			if bool(d.bluff):
				_bluffing[s.id] = true
			_round_bet += int(d.n)
			_raises += 1
			_put(s, _round_bet - int(s.put))
			_did(s, String(d.move))
		"call":
			_call(s)
			_did(s, "call")
		"check":
			_did(s, "check")
		_:
			_fold(s, true)
			_did(s, "fold")
	_next_turn()


## What a man does with `share` (his odds, 0..1) against `opp` others, `to_call` to stay in a pot of
## `pot`, by his `nature` (#1294; config/card_game.json `natures`): {move: check/bet/call/raise/fold,
## n (what a bet or raise adds, 1..`lim`), bluff}. `r` is his share over a fair one (1: an even chance
## among them); he opens past `open` and raises past `raise`, calls when his share's worth the price
## (`call` times the pot's odds) or now and then regardless (`loose`), and bets or raises on nothing
## `bluff` of the time. Pure: the tests play it seeded.
static func decide(nature: Dictionary, share: float, opp: int, to_call: int, pot: int, can_raise: bool, lim: int, rng: RandomNumberGenerator) -> Dictionary:
	var r := share * float(maxi(opp, 1) + 1)
	var bluff := float(nature.get("bluff", 0.05))
	if to_call <= 0:
		if can_raise and r >= float(nature.get("open", 1.3)) and rng.randf() < float(nature.get("open_chance", 0.85)):
			return {"move": "bet", "n": _bet_size(nature, r, lim), "bluff": false}
		if can_raise and r < 1.0 and rng.randf() < bluff:
			return {"move": "bet", "n": _bluff_size(nature, lim), "bluff": true}
		return {"move": "check", "n": 0, "bluff": false}
	var price := float(to_call) / float(maxi(pot + to_call, 1))
	if can_raise and r >= float(nature.get("raise", 1.8)) and rng.randf() < float(nature.get("raise_chance", 0.6)):
		return {"move": "raise", "n": _bet_size(nature, r, lim), "bluff": false}
	if share >= price * float(nature.get("call", 1.0)):
		return {"move": "call", "n": 0, "bluff": false}
	if can_raise and rng.randf() < bluff * 0.5:
		return {"move": "raise", "n": _bluff_size(nature, lim), "bluff": true}
	if rng.randf() < float(nature.get("loose", 0.1)):
		return {"move": "call", "n": 0, "bluff": false}
	return {"move": "fold", "n": 0, "bluff": false}


## A bet's size by how strong he is: 1 at a fair share, toward the limit by `size` as it grows.
static func _bet_size(nature: Dictionary, r: float, lim: int) -> int:
	var k := clampf((r - 1.0) / 1.5, 0.0, 1.0) * float(nature.get("size", 0.5)) * 1.6
	return clampi(roundi(1.0 + float(lim - 1) * k), 1, lim)


## A bluff's size: big enough to scare, by his `size`.
static func _bluff_size(nature: Dictionary, lim: int) -> int:
	return clampi(roundi(1.0 + float(lim - 1) * float(nature.get("size", 0.5))), 1, lim)


# --- The men's odds (#1294) -------------------------------------------------------------------------

## His odds to work out: `he_draws` before the draw. Against however many are in now.
func _queue_odds(s: Dictionary, he_draws: bool) -> void:
	odds.erase(s.id)
	var opp := maxi(_in_hand().size() - 1, 1)
	_odds_q.append([s.id, betting_round, he_draws, opp, 0.0, 0, Poker.unseen(s.cards), (s.cards as Array).duplicate()])


## A few deals a frame (`odds.per_frame` in all, `odds.samples` a man): the queue's first man first.
func _work_odds() -> void:
	var o: Dictionary = data.get("odds", {})
	var budget := int(o.get("per_frame", 4)) * maxi(int(ceil(speed)), 1)
	var want := int(o.get("samples", 100))
	var fwa := bool(_draw_rule("four_with_ace", true))
	while budget > 0 and not _odds_q.is_empty():
		var j: Array = _odds_q[0]
		j[4] = float(j[4]) + Poker.equity_sample(j[7], int(j[3]), rng, j[6], bool(j[2]), fwa)
		j[5] = int(j[5]) + 1
		budget -= 1
		if int(j[5]) >= want:
			odds[j[0]] = {"share": float(j[4]) / float(j[5]), "opp": int(j[3]), "round": int(j[1])}
			_odds_q.pop_front()


## His share now, against `opp` others (his odds were against `odds.opp`: a man folded since, each
## other hand beaten about as often as ever).
func share_now(id: String, opp: int) -> float:
	var o: Dictionary = odds.get(id, {})
	if o.is_empty():
		return 1.0 / float(opp + 1)
	var was := maxi(int(o.opp), 1)
	if opp == was:
		return float(o.share)
	var each := pow(maxf(float(o.share), 0.0001), 1.0 / float(was))
	return pow(each, float(maxi(opp, 1)))


func _did(s: Dictionary, move: String) -> void:
	_acted[s.id] = true
	last_move[s.id] = move
	if move in ["bet", "raise"] and you_in():
		_prompt(String(data.you.they_bet).replace("{who}", String((s.who as Node).name)).replace("{n}", str(_round_bet)), 2.0)
	if move in ["bet", "raise", "call"]:
		_reach_for(s.id, "r", _pot_at() + Vector3.UP * 0.03, _beat("chip_fly_s") * 2.5)
	_say(s.who, move)


## You call (or check, nothing to call): the nod, PlayerCards' key, the bridge's and the tests'.
func you_call() -> bool:
	if not your_turn():
		return false
	var s: Dictionary = seats[_turn]
	var to_call := _round_bet - int(s.put)
	_you_turn = false
	_call(s)
	_prompt(String(data.you.you_call if to_call > 0 else data.you.you_check), 1.5)
	if to_call > 0:
		# Your call answered (#1279): the man who bet it, or whoever's next.
		_say(_next_man(), "you_call", {}, true)
		you_did.emit(&"call", {"men": _men()})
	else:
		# A check: a word now and then (the table's own pace), their eyes on you as ever.
		_say(_next_man(), "you_check")
	_next_turn()
	return true


## You fold: the shake, PlayerCards' key.
func you_fold() -> bool:
	if not your_turn():
		return false
	_you_turn = false
	_fold(seats[_turn], true)
	_prompt(String(data.you.you_fold), 1.5)
	you_did.emit(&"fold", {"men": _men()})
	_next_turn()
	return true


func your_turn() -> bool:
	return _you_turn and _turn >= 0 and _turn < seats.size() and seats[_turn].id == YOU and state == &"bet"


## Your raise's size, `d` more or less (1 .. the round's limit; #1294).
func you_more(d: int) -> int:
	you_amount = clampi(you_amount + d, 1, limit())
	if your_turn():
		_prompt(String(data.you.get("amount", "Raise by {n}")).replace("{n}", str(you_amount)), 1.5)
	return you_amount


## You raise (#1279: fire on your turn, PlayerCards; the bridge's and the tests' too) by `n` (else your
## `you_amount`; #1294: 1 .. the round's `limit`), if the raises aren't spent and you've the chips to go
## past the call. A raise on a hand under `call_at` is a bluff, known only to you till it's shown down.
## The next man to act answers it.
func you_raise(n := -1) -> bool:
	if not your_turn():
		return false
	var s: Dictionary = seats[_turn]
	var by := clampi(n if n > 0 else you_amount, 1, limit())
	var to_call := _round_bet - int(s.put)
	if _raises >= int(data.get("max_raises", 2)) or int(stacks.get(YOU, 0)) < to_call + by:
		_prompt(String(data.you.get("no_raise", "You can't raise that")), 1.5)
		return false
	_you_turn = false
	_round_bet += by
	_raises += 1
	_put(s, _round_bet - int(s.put))
	_acted[YOU] = true
	last_move[YOU] = "raise"
	var weak := Poker.strength(s.cards) < _play("call_at")
	_you_bluffing = _you_bluffing or weak
	_prompt(String(data.you.get("you_raise", "You raise it to {n}")).replace("{n}", str(_round_bet)), 1.5)
	_say(_next_man(), "you_raise", {"n": str(_round_bet)}, true)
	you_did.emit(&"raise", {"men": _men(), "bluff": weak})
	_next_turn()
	return true


## Your cards, in their slots (empty when you're not dealt in).
func your_cards() -> Array:
	var s := _seat(YOU)
	return (s.cards as Array).duplicate() if not s.is_empty() else []


## At your draw (#1294): mark or unmark the card in `slot` to throw. False past what the rule lets you.
func you_mark(slot: int) -> bool:
	if not you_drawing or slot < 0 or slot > 4:
		return false
	if you_marks.has(slot):
		you_marks.erase(slot)
		return true
	var most := int(_draw_rule("most", 3))
	if you_marks.size() >= most + (1 if bool(_draw_rule("four_with_ace", true)) else 0):
		_prompt(String(data.you.get("draw_most", "No more than {n}")).replace("{n}", str(most)), 1.5)
		return false
	you_marks.append(slot)
	return true


## At your draw: throw what you've marked (else `throw`) and be dealt as many. False when it's past the
## rule (three, four only keeping an ace): you choose again.
func you_draw(throw: Variant = null) -> bool:
	if not you_drawing:
		return false
	var s := _seat(YOU)
	var out: Array[int] = []
	for i: int in (throw if throw != null else you_marks):
		out.append(i)
	out.sort()
	if not Poker.can_throw(s.cards, out, int(_draw_rule("most", 3)), bool(_draw_rule("four_with_ace", true))):
		_prompt(String(data.you.get("draw_rule", "Three at most; four keeping an ace")), 2.0)
		return false
	you_drawing = false
	you_marks.clear()
	_draw_for(s, out)
	return true


## The next man after you still in the hand (who answers your bet), else any man sat.
func _next_man() -> Variant:
	var order := _from_dealer()
	var at := -1
	for i in order.size():
		if order[i].id == YOU:
			at = i
	for k in range(1, order.size()):
		var o: Dictionary = order[(at + k) % order.size()]
		if o.id != YOU and o.in:
			return o.who
	return _a_man()


## A shout from you sat here (#1279, PlayerWounds: G at the table): a cheat called on the man you face.
func _on_shouted(speaker: Node, kind: StringName) -> void:
	if kind == &"cheat" and speaker is Player and _you_seated:
		var cam := (speaker as Player).camera
		var best: Node3D = null
		var best_ang := 40.0
		var awake := _awake_men()
		for m: Node3D in awake:
			var ang := rad_to_deg((-cam.global_basis.z).angle_to(m.global_position + Vector3.UP * 1.1 - cam.global_position))
			if ang < best_ang:
				best = m
				best_ang = ang
		if best == null:
			# Nobody faced: the table's cheat, if he's sat at it and awake (#1529: Earl, shot and down by his
			# kicked-out chair, answered "Cheat? Me?").
			var cheat: Variant = _seat(String((data.get("cheat", {}) as Dictionary).get("who", ""))).get("who")
			best = cheat if awake.has(cheat) else null
		accuse(best)


## The men sat at the table with you and awake (who can be called a cheat and answer it).
func _awake_men() -> Array:
	return _men().filter(func(m: Node3D) -> bool: return m is HumanBody and (m as HumanBody).physiology.is_conscious())


## Is there a man at the table to call a cheat (PlayerWounds' G sat at the cards)?
func can_accuse() -> bool:
	return not _awake_men().is_empty()


## You call `man` a cheat (#1279). True when he's the table's cheat and dealt himself from the bottom
## this hand or the last (`cheat`): he's caught, blusters, the others turn on him. Else it's a lie on an
## honest man: he takes it hard and the table with him. The hand stops either way (it deals again when
## it's calm); once each `accuse_gap_s`. Returns &"cheat_true" / &"cheat_false" / &"".
func accuse(man: Variant) -> StringName:
	if man == null or not is_instance_valid(man) or not man is HumanBody or _clock - _accused_at < float(data.get("accuse_gap_s", 20.0)):
		return &""
	_accused_at = _clock
	var id := id_of(man)
	var caught := id == String((data.get("cheat", {}) as Dictionary).get("who", "")) and _cheat_hand >= 0 and hands - _cheat_hand <= 1
	_say(man, "caught" if caught else "accused", {}, true)
	for m: Node3D in _men():
		if m != man:
			_say(m, "cheat_seen" if caught else "accused_seen", {}, true)
			break
	var verb := &"cheat_true" if caught else &"cheat_false"
	last_accused = {"who": id, "verb": String(verb), "hand": hands, "at": snappedf(_clock, 0.01)}
	if state not in [&"idle", &"stopped"]:
		interrupt(&"accused")
	you_did.emit(verb, {"men": _men(), "accused": man})
	return verb


# --- Your cheat (#1483) ----------------------------------------------------------------------------

func _cheat_d() -> Dictionary:
	return data.get("you_cheat", {})


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null


## His row for the cheat (`you_cheat.men`, else `you_cheat.man`): eye, temper, drink.
func cheat_row(id: String) -> Dictionary:
	var d := _cheat_d()
	var row: Dictionary = (d.get("man", {}) as Dictionary).duplicate()
	row.merge((d.get("men", {}) as Dictionary).get(id, {}), true)
	return row


## The men sat here who won't play with you (`refuses`, ValleyFolk: they caught you lately); told once
## a sitting, in their words.
func _refusing() -> bool:
	if not refuses.is_valid():
		return false
	var ids: Array = refuses.call(_men().map(func(m: Node3D) -> String: return id_of(m)))
	if ids.is_empty():
		_refused = []
		return false
	if _refused.is_empty():
		_prompt(String(data.you.get("refused", "They won't deal you in")), 3.0)
		var m: Variant = _seat_man(String(ids[0]))
		_say(m, "refuse", {}, true)
		you_did.emit(&"refused", {"men": ids.map(func(i: String) -> Variant: return _seat_man(i)).filter(func(x: Variant) -> bool: return x != null)})
	_refused = ids
	return true


func _seat_man(id: String) -> Variant:
	for m: Node3D in _men():
		if id_of(m) == id:
			return m
	return null


## Where your hands are at the table (the middle of your cards, a hand's height over them).
func _your_hands() -> Vector3:
	var s := _seat(YOU)
	if s.is_empty():
		var p := _player()
		return p.global_position + Vector3.UP * 0.9 if p else centre()
	return _card_at(s.chair, 2).origin + Vector3.UP * 0.12


## Who might see your hands: the men at the table and anyone within `far_m` (each with his Senses).
func _onlookers() -> Array:
	var out: Array = _men()
	if not is_inside_tree():
		return out
	var at := _your_hands()
	var far := float(_cheat_d().get("far_m", 9.0))
	for n: Node in get_tree().get_nodes_in_group(&"people"):
		var m := n as HumanBody
		if m == null or out.has(m) or not m.physiology.is_conscious() or m.global_position.distance_to(at) > far:
			continue
		out.append(m)
	return out


## You cheated (`form`: bottom, palm): each man who might see it does or doesn't, by his own eyes; the
## ones who did answer it.
func _you_cheated(form: String) -> void:
	cheats_by_you += 1
	_you_cheat_hand = hands
	var d := _cheat_d()
	var p := _player()
	var at := _your_hands()
	var your_drink := 0.0
	if p != null and p.drink != null:
		your_drink = p.drink.units / maxf(float(p.drink.d.get("drunk_at", 4.0)), 0.1)
	var chances := {}
	var noticed: Array = []
	for m: Node3D in _onlookers():
		var id := id_of(m)
		var b := m.get_node_or_null(^"Brain")
		var senses: Senses = b.get(&"senses") as Senses if b != null else null
		if senses == null or p == null or not senses.sees(p):
			chances[id] = 0.0
			continue
		var row := cheat_row(id)
		var to := at - senses.eye()
		var deg := rad_to_deg(senses.facing().angle_to(to))
		var c := TableCheat.chance(d, form, deg, senses.light_on(p), to.length(), float(row.get("eye", 0.5)),
				float(row.get("drink", 0.0)), your_drink)
		chances[id] = c
		if rng.randf() < c:
			noticed.append(m)
	last_cheat = {"form": form, "hand": hands, "chances": chances, "noticed": noticed.map(func(m: Node3D) -> String: return id_of(m)),
			"rungs": {}, "answer": &"", "by": ""}
	if noticed.is_empty():
		you_did.emit(&"cheat", {"men": [], "form": form, "seen": false})
		return
	_answer_cheat(noticed, form)


## The men who saw it answer by who they are (TableCheat.score, rung): the hardest answer is given, a
## second man who saw it backs him.
func _answer_cheat(noticed: Array, form: String) -> void:
	var d := _cheat_d()
	var top: HumanBody = null
	var best := -1
	var pot_was := pot
	for m: Node3D in noticed:
		var id := id_of(m)
		var row := cheat_row(id)
		var b := m.get_node_or_null(^"Brain")
		var dials: Variant = b.get(&"dials") if b != null else null
		var nerve := float((dials as Dictionary).get("nerve", 0.5)) if dials is Dictionary else 0.5
		var warmth := 0.0
		if regard != null and m is HumanBody:
			warmth = TownRegard.warmth(regard.opinions((m as HumanBody).person_id))
		var temper := float(row.get("temper", 0.4))
		# Caught you before: what the town keeps of it (TownRegard, saved), else this table's count.
		var before := int(caught_you.get(id, 0))
		if regard != null and m is HumanBody:
			before = maxi(before, ceili(float((regard.deeds.get((m as HumanBody).person_id, {}) as Dictionary).get("_n_cheated", 0.0)) / maxf(regard._d("to_him", 2.0), 1.0)))
		var r := TableCheat.rung(d, TableCheat.score(d, temper, nerve, pot, warmth, before), temper, pot)
		if _seat(id).is_empty() and r >= TableCheat.ANSWERS.find(&"throw_in"):
			r = TableCheat.ANSWERS.find(&"called")  # not in the hand: he tells the table, out loud
		last_cheat.rungs[id] = r
		caught_you[id] = int(caught_you.get(id, 0)) + 1
		_glare[id] = _clock + float(d.get("glare_s", 6.0))
		if r > best and m is HumanBody:
			best = r
			top = m as HumanBody
	if top == null:
		return
	var ans := TableCheat.ANSWERS[best]
	last_cheat.answer = ans
	last_cheat.by = id_of(top)
	var playing := state not in [&"idle", &"stopped", &"between", &"showdown"]
	match ans:
		&"word":
			_say(top, "cheat_word", {}, true)
		&"throw_in":
			_say(top, "cheat_throw", {}, true)
			var s := _seat(id_of(top))
			if playing and not s.is_empty() and s.in:
				_fold(s, false)
				if state == &"bet" and _turn >= 0 and _turn < seats.size() and seats[_turn] == s:
					_next_turn()
				elif _in_hand().size() <= 1 and state in [&"bet", &"draw"]:
					_showdown()
		&"pot_back", &"called", &"gun":
			_say(top, "cheat_pot" if ans == &"pot_back" else ("cheat_gun" if ans == &"gun" else "cheat_called"), {}, true)
			if ans != &"pot_back":
				Events.shouted.emit(top, &"cheat")
			if ans == &"gun":
				# His hand to his hip and held there (a hothead's warning, not a draw: Relations' THREAT
				# rung when he has a ladder of his own).
				var g: Dictionary = d.get("gun", {})
				_reach_for(id_of(top), "r", top.global_position + top.global_basis.x * -0.2 + Vector3.UP * 0.95, float(g.get("hold_s", 4.0)))
				var rel: Variant = top.get_node_or_null(^"Brain").get(&"relations") if top.get_node_or_null(^"Brain") != null else null
				if rel is Relations and _player() != null:
					(rel as Relations).perceive(_player(), &"cheated", top)
			if playing:
				_pot_back()
				interrupt(&"cheat")
	# A second man who saw it backs him.
	for m: Node3D in noticed:
		if m != top and int(last_cheat.rungs.get(id_of(m), 0)) >= 1:
			_say(m, "cheat_seen_too", {}, true)
			break
	you_did.emit(&"cheated", {"men": noticed, "form": form, "answer": ans, "by": top, "loud": best >= TableCheat.ANSWERS.find(&"called"),
			"table": _men(), "pot": pot_was})


## The pot back to whoever put it in this hand (a cheat's hand doesn't count).
func _pot_back() -> void:
	for s in seats:
		var n := int(s.get("paid", 0))
		if n > 0:
			stacks[s.id] = int(stacks.get(s.id, 0)) + n
			pot -= n
			s.paid = 0
	pot = maxi(pot, 0)
	_dirty = true


func _call(s: Dictionary) -> void:
	_acted[s.id] = true
	last_move[s.id] = "call" if _round_bet > int(s.put) else "check"
	_put(s, _round_bet - int(s.put))


func _fold(s: Dictionary, said: bool) -> void:
	s.in = false
	_acted[s.id] = true
	last_move[s.id] = "fold"
	# His cards pushed in, face down.
	for card in _cards:
		if card.get("owner", "") == s.id:
			_fly(card, _muck_at(_mucked), false)
			card.owner = ""
			_mucked += 1
	if s.id == YOU and said:
		for o in _in_hand():
			_say(o.who, "you_fold", {}, true)
			break


## `n` chips from his stack to the pot (what he has, at most).
func _put(s: Dictionary, n: int) -> void:
	n = clampi(n, 0, int(stacks.get(s.id, 0)))
	if n <= 0:
		return
	stacks[s.id] = int(stacks[s.id]) - n
	s.put = int(s.put) + n
	s["paid"] = int(s.get("paid", 0)) + n
	pot += n
	for i in mini(n, 3):
		_chip_flights.append({"from": _chips_at(s.chair) + Vector3.UP * CHIP_H * 2.0, "to": _pot_at(), "t": -0.08 * i, "colour": i % CHIP_COLOURS.size()})
		_pot_flying += 1
	_dirty = true


func _draw_step() -> void:
	if you_drawing:
		# Waiting on your choice; out of time, you draw what you'd marked (or stand pat).
		if _t <= 0.0 and not you_draw():
			you_draw([])
		return
	if _t > 0.0:
		return
	var order := _from_dealer()
	_draw_i += 1
	while _draw_i < order.size() and not order[_draw_i].in:
		_draw_i += 1
	if _draw_i >= order.size():
		_begin_round(1)
		return
	var s: Dictionary = order[_draw_i]
	if s.id == YOU:
		you_drawing = true
		you_marks.clear()
		_t = _beat("you_wait_s") * float(data.beats.get("you_draw_x", 1.5))
		_prompt(String(data.you.get("your_draw", "Your draw")), _t)
		return
	_draw_for(s, Poker.discards(s.cards, bool(_draw_rule("four_with_ace", true))))


## His cards in `out` (slots) thrown in face down, and as many dealt him.
func _draw_for(s: Dictionary, out: Array[int]) -> void:
	# Yours (#1483): the key held as you draw, the first card you're dealt is one palmed that pairs the
	# best of what you kept.
	var palm: bool = s.id == YOU and you_cheating and not out.is_empty()
	var kept: Array = []
	for k in 5:
		if not out.has(k):
			kept.append(s.cards[k])
	var palmed := false
	for k in out:
		for card in _cards:
			if card.get("owner", "") == s.id and card.get("slot", -1) == k:
				_fly(card, _muck_at(_mucked), false)
				card.owner = ""
				_mucked += 1
		var c: int = deck.pop_back()
		if palm and not palmed and not kept.is_empty():
			var to := _pairing(kept, c)
			palmed = to != c
			c = to
		s.cards[k] = c
		_add_card(c, _deck_at(), _card_at(s.chair, k, 1), false, 0.25 + 0.12 * out.find(k), s.id, k)
	last_move[s.id] = "draw %d" % out.size()
	if s.id == YOU:
		_prompt(String(data.you.you_draw).replace("{n}", str(out.size())) if not out.is_empty() else String(data.you.you_stand_pat), 1.6)
	else:
		_say(s.who, "draw_%d" % mini(out.size(), 3))
	_reach_for(dealer_id, "r", _card_at(s.chair, 2).origin.lerp(_deck_at().origin, 0.5), _beat("draw_s") * 0.7)
	_t = _beat("draw_s")
	if palmed:
		_you_cheated("palm")


func _showdown() -> void:
	var live := _in_hand()
	_turn = -1
	_you_turn = false
	you_drawing = false
	var best: Array[Dictionary] = []
	for s in live:
		if best.is_empty() or Poker.compare(s.cards, best[0].cards) > 0:
			best = [s]
		elif Poker.compare(s.cards, best[0].cards) == 0:
			best.append(s)
	var shown := live.size() > 1
	if shown:
		for card in _cards:
			for s in live:
				if card.get("owner", "") == s.id:
					_fly(card, card.to, true)
	var share := pot / maxi(best.size(), 1)
	var won := pot
	for w in best:
		stacks[w.id] = int(stacks[w.id]) + share
		wins[w.id] = int(wins.get(w.id, 0)) + 1
		for i in mini(share, 4):
			_chip_flights.append({"from": _pot_at() + Vector3.UP * CHIP_H * 3.0, "to": _chips_at(w.chair), "t": -0.1 * i - 0.4, "colour": i % CHIP_COLOURS.size()})
		_reach_for(w.id, "r", _pot_at() + Vector3.UP * 0.02, 1.4)
	pot -= share * best.size()
	var w0: Dictionary = best[0] if not best.is_empty() else {}
	last_winner = String(w0.get("id", ""))
	last_hand = Poker.name(w0.cards) if not w0.is_empty() else ""
	var you := _seat(YOU)
	var you_lost: bool = not w0.is_empty() and w0.id != YOU and not you.is_empty() and bool(you.in)
	if not w0.is_empty():
		if w0.id == YOU:
			_prompt(String(data.you.you_win).replace("{hand}", last_hand) if shown else String(data.you.you_win).replace(" with {hand}", ""), 3.0)
			# Your win answered (#1279): shown down, or taken with nobody left to see (a bluff that
			# worked looks the same to them: they never saw your cards).
			for o in seats:
				if o.id != YOU:
					_say(o.who, "you_win" if shown else "you_win_quiet", {}, true)
					break
			var big := won >= int(data.get("needle_pot", 8))
			if big:
				_needle = true
			# `cleaned`: a pot big enough to say it cleaned the table out (#1529: not of a pot of two chips).
			you_did.emit(&"won_pot", {"men": _men(), "pot": won, "shown": shown, "cleaned": big})
		elif you_lost:
			# You played it to the end and lost (#1279): your raise on nothing shown up is a bluff called,
			# not an ordinary loss.
			var called := _you_bluffing and shown
			_say(w0.who, "bluff_called" if called else "you_lose", {"hand": last_hand}, true)
			you_did.emit(&"bluff_called" if called else &"lost_pot", {"men": _men(), "pot": won, "bluff": called})
		else:
			_say(w0.who, "win" if shown else "win_quiet", {"hand": last_hand[0].to_upper() + last_hand.substr(1)}, true)
			for o in live:
				if o.id != w0.id and o.id != YOU:
					_say(o.who, "lose", {}, false, w0.who)
					break
	hands += 1
	hand_done.emit(last_winner, won, last_hand)
	state = &"showdown"
	_t = _beat("showdown_s")
	_dirty = true


# --- Saying and doing ----------------------------------------------------------------------------

func _lines(who: Node3D, kind: String) -> Array:
	var lines: Dictionary = data.get("lines", {})
	var own: Dictionary = (lines.get("by", {}) as Dictionary).get(id_of(who), {})
	var out: Array = own.get(kind, lines.get(kind, []))
	return out.map(func(w: Variant) -> String: return String(w.text) if w is Dictionary else String(w))  # (a wording may be {text, needs}, #2089)


## `text` with its {slots} filled, a sentence begun by one in a capital (#1879: "Not your hand, friend. a full house, ...").
static func filled(text: String, fill: Dictionary) -> String:
	for k: String in fill:
		var slot := "{%s}" % k
		var at := text.find(slot)
		while at >= 0:
			var v := String(fill[k])
			if v != "" and (at == 0 or text.substr(0, at).strip_edges().right(1) in [".", "!", "?"]):
				v = v[0].to_upper() + v.substr(1)
			text = text.substr(0, at) + v + text.substr(at + slot.length())
			at = text.find(slot, at + v.length())
	return text


## A line of `kind` from him (sometimes: say_chance, a man at most every say_gap_s; `always`).
func _say(who: Variant, kind: String, fill := {}, always := false, to: Node3D = null) -> void:
	if who == null or not is_instance_valid(who) or not who is HumanBody:
		return
	var id := id_of(who)
	if not always and (_clock - float(_said.get(id, -INF)) < float(data.get("say_gap_s", 2.5)) or rng.randf() > float(data.get("say_chance", 0.5))):
		return
	var pick := _lines(who, kind)
	# A wording that claims something (the drifter's "...Earl." when Earl's the one who won) only if it's so (#2089).
	pick = pick.filter(func(l: Variant) -> bool: return not Speech.true_wordings(who, "card." + kind, [l], {"to": to}).is_empty())
	if pick.is_empty():
		return
	# Not a line the table's said within `same_line_s` (#1184: "Same game, gents." and "My deal. Ante up,
	# boys." came round every few hands in ten minutes); all said lately: he says nothing. A win's the
	# same (#1213: the stalest win line, said whatever, made "Nobody? Then that's mine." four times in
	# twelve minutes): his own spent, the table's own words, then silence; the chips say who won.
	var gap := float(data.get("same_line_s", 600.0))
	var fresh := pick.filter(func(l: Variant) -> bool: return _clock - float(_line_at.get(String(l), -INF)) >= gap)
	if fresh.is_empty() and kind.begins_with("win"):
		var common: Array = (data.get("lines", {}) as Dictionary).get(kind, [])
		pick = pick + common.filter(func(l: Variant) -> bool: return not pick.has(l))
		fresh = pick.filter(func(l: Variant) -> bool: return _clock - float(_line_at.get(String(l), -INF)) >= gap)
	# Nor words one who'd hear him has heard today (#1426: the town's barks' hearers, in the valley).
	var vf := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk if is_inside_tree() else null
	if not always and vf != null and vf.room != null and vf.room.hushed((who as HumanBody).global_position):
		return  # (nobody calls his hand through a fight or a drawn gun, #2286: "Raise." over a man being beaten)
	var who_hears: Array = vf.barks.hearers(String(id)) if vf != null and vf.barks != null else []
	if not who_hears.is_empty():
		fresh = fresh.filter(func(l: Variant) -> bool: return not vf.barks.any_heard(who_hears, TownBarks.key_of("card." + kind, String(l)), vf.town_day()))
	if fresh.is_empty():
		return
	var text := String(fresh[rng.randi() % fresh.size()])
	_line_at[text] = _clock
	var own_needs := Speech.wording_needs("card." + kind, text)
	if not who_hears.is_empty():
		vf.barks.hear(who_hears, TownBarks.key_of("card." + kind, text), vf.town_day())
	text = filled(text, fill)
	_said[id] = _clock
	# Timed on its own (inside `card_game`): its listeners are the faces', the subtitles', the news's.
	var t0 := Prof.start()
	_own_say = true
	Speech.say(who, text, {"key": "card." + kind, "needs": own_needs, "to": to,
			"tier": (Speech.Tier.SCENE if kind.begins_with("cheat") or kind in ["accused", "accused_seen", "caught"] else Speech.Tier.PLAYER) if always else Speech.Tier.HAPPENING})  # (the table's talk over idle chat: his line breaks off an exchange he's in)
	_own_say = false
	Prof.stop(&"card_say", t0)


## One of the men sat at the table (not you), at random; null if none.
func _a_man() -> Variant:
	var men := sat().filter(func(x: Array) -> bool: return id_of(x[1]) != YOU)
	return men[rng.randi() % men.size()][1] if not men.is_empty() else null


func _prompt(text: String, seconds: float) -> void:
	var p := get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null
	if p and p.wounds and p.seat and p.seat.seated() and chairs.has(p.seat.chair):
		p.wounds.say(text, seconds)
		_prompted = text


## The table's last word to you down with the hand it was for (#1879: "Your draw: ..." up 12 s over Cody's shouting).
func _unsay_turn() -> void:
	var p := get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() and _prompted != "" else null
	if p and p.wounds:
		p.wounds.unsay(_prompted)
	_prompted = ""


func _reach_for(id: String, side: String, at: Vector3, seconds: float) -> void:
	if id == YOU or id == "":
		return
	_reach[id + side] = [id, side, at, _clock + seconds, _clock]


## Each tick: the men's hands where the game has them, their eyes on the table.
func _act() -> void:
	if state in [&"idle", &"stopped"]:
		return
	var c := centre()
	for s in seats:
		if not is_instance_valid(s.who):
			continue
		var man := s.who as HumanBody
		if man == null or man.limp or s.chair.seated != man:
			continue
		var life := man.get_node_or_null(^"FaceLife") as FaceLife
		if life:
			var look := c
			if _turn >= 0 and _turn < seats.size() and seats[_turn].id != s.id:
				var other: Node3D = seats[_turn].who if is_instance_valid(seats[_turn].who) else null
				if other == null:
					continue
				look = other.global_position + Vector3.UP * 1.15 if other is HumanBody else (other as Player).camera.global_position
			# The bluffer's tell (#1294): on nothing, his eyes stay on you.
			var you := _seat(YOU)
			if s.in and _bluffing.has(s.id) and nature_of(s.id).tell == "stare" and not you.is_empty() and you.who is Player:
				look = (you.who as Player).camera.global_position
			# A hard look at the man he caught cheating (#1483).
			if _clock < float(_glare.get(s.id, -INF)):
				var p := _player()
				if p != null:
					look = p.camera.global_position
			life.attend_to(look)
		_tell(s)
	for k: String in _reach.keys():
		var r: Array = _reach[k]
		var who: Variant = _seat(r[0]).get("who")
		var man := who as HumanBody if is_instance_valid(who) else null
		if man == null or _clock > float(r[3]) or man.limp:
			_reach.erase(k)
			continue
		# Out to it and back: eased in and out over a quarter second each way.
		var ease := minf(clampf((_clock - float(r[4])) * 4.0, 0.0, 1.0), clampf((float(r[3]) - _clock) * 4.0, 0.0, 1.0))
		man.reach_to(String(r[1]), r[2], Vector3.UP, ease)


## A man's tell (#1294; `tells`, his `men` row): strong (his share past `tells.chips_at` of a fair one),
## the chips man's hand goes to his chips now and then while another acts (`every_s`, `chance`).
func _tell(s: Dictionary) -> void:
	if not s.in or s.id == YOU or (_turn >= 0 and _turn < seats.size() and seats[_turn].id == s.id):
		return
	var nat := nature_of(s.id)
	if nat.tell != "chips" or _clock < float(_tell_at.get(s.id, 0.0)):
		return
	var tl: Dictionary = data.get("tells", {})
	var every: Array = tl.get("every_s", [2.5, 5.0])
	_tell_at[s.id] = _clock + rng.randf_range(float(every[0]), float(every[1]))
	if strong(s.id) and rng.randf() < float(tl.get("chance", 0.7)):
		_reach_for(s.id, "l", _chips_at(s.chair) + Vector3.UP * 0.03, float(tl.get("touch_s", 1.1)))
		tells_shown += 1


## He holds better than a fair share by `tells.chips_at` (what the chips man's tell gives away).
func strong(id: String) -> bool:
	var opp := maxi(_in_hand().size() - 1, 1)
	return odds.has(id) and share_now(id, opp) * float(opp + 1) >= float((data.get("tells", {}) as Dictionary).get("chips_at", 1.5))


# --- Cards and chips on the table -------------------------------------------------------------------

func _add_card(c: int, from: Transform3D, to: Transform3D, up: bool, delay := 0.0, owner := "", slot := -1) -> void:
	if owner == "":
		# Dealt: whose it is, its slot (its place in his row).
		for x in seats:
			if x.cards.has(c):
				owner = x.id
				slot = x.cards.find(c)
	var card := {"c": c, "from": from, "to": to, "t": -delay, "up": up, "was_up": up, "owner": owner, "slot": slot}
	_cards.append(card)
	_dirty = true


## It goes to `to` (a hop), turned `up` or down on the way.
func _fly(card: Dictionary, to: Transform3D, up: bool) -> void:
	card.from = _card_xform(card, true)
	card.was_up = card.up
	card.to = to
	card.t = 0.0
	card.up = up
	_dirty = true


## Where it is (`flat`: its place without the face-down turn).
func _card_xform(card: Dictionary, flat := false) -> Transform3D:
	var k := clampf(float(card.t) / _beat("card_fly_s"), 0.0, 1.0)
	var a: Transform3D = card.from
	var b: Transform3D = card.to
	var x := a.interpolate_with(b, k)
	x.origin.y += sin(k * PI) * 0.05
	if flat:
		return x
	# Face down is the card over on its long axis; turned up in the air (the turn's half way at the top).
	var was := 0.0 if bool(card.get("was_up", card.up)) else PI
	var now := 0.0 if bool(card.up) else PI
	return Transform3D(x.basis * Basis(Vector3.BACK, lerpf(was, now, k)), x.origin)


func _clear_table() -> void:
	_cards.clear()
	_mucked = 0
	_chip_flights.clear()
	_pot_flying = 0
	_reach.clear()
	_dirty = true


func _animate(dt: float) -> void:
	# (A card in the air draws the cards again, a chip the chips; anything else changed, both, #2145.)
	var cards_fly := false
	var chips_fly := false
	var fly := _beat("card_fly_s")
	for card in _cards:
		if float(card.t) < fly:
			card.t = float(card.t) + dt
			cards_fly = true
	var cf := _beat("chip_fly_s")
	for i in range(_chip_flights.size() - 1, -1, -1):
		var f: Dictionary = _chip_flights[i]
		f.t = float(f.t) + dt
		chips_fly = true
		if float(f.t) >= cf:
			if (f.to as Vector3).is_equal_approx(_pot_at()):
				_pot_flying = maxi(_pot_flying - 1, 0)
			_chip_flights.remove_at(i)
	if _dirty or cards_fly:
		_draw_cards()
	if _dirty or chips_fly:
		_draw_chips()
	_dirty = false


## Lift your cards off the table into your hand (PlayerCards), or lay them back down.
func lift(on: bool) -> void:
	if on != lifted:
		lifted = on
		_dirty = true


func _draw_cards() -> void:
	var mm := _card_mm.multimesh
	var fly := _beat("card_fly_s")
	# Yours in your hand while you hold them (once they've landed), not on the table.
	var shown := _cards.filter(func(c: Dictionary) -> bool:
		return float(c.t) >= 0.0 and not (lifted and c.get("owner", "") == YOU and float(c.t) >= fly and not c.up))
	var deck_n := mini(deck.size(), 12) if state not in [&"idle", &"between"] and not seats.is_empty() else 0
	mm.instance_count = shown.size() + deck_n
	var i := 0
	for card in shown:
		mm.set_instance_transform(i, _card_xform(card))
		mm.set_instance_custom_data(i, Color(float(card.c), 0.0, 0.0, 0.0))
		i += 1
	var d := _deck_at()
	for k in deck_n:
		mm.set_instance_transform(i, Transform3D(d.basis * PlayingCards.FACE_DOWN, d.origin + Vector3.UP * (k * 0.0012 - 0.005)))
		mm.set_instance_custom_data(i, Color(float(PlayingCards.BACK), 0.0, 0.0, 0.0))
		i += 1


func _draw_chips() -> void:
	var xs: Array[Transform3D] = []
	var cs: Array[Color] = []
	var coin_xs: Array[Transform3D] = []
	for s in seats:
		_stack(xs, cs, _chips_at(s.chair), int(stacks.get(s.id, 0)))
		# His silver beside his chips (yours: what's in your purse, a dollar a coin).
		var n := int(coins.get(s.id, 0)) if s.id != YOU else _your_dollars()
		var d := _dir(s.chair)
		var at := _chips_at(s.chair) + d.cross(Vector3.UP) * 0.075 + d * 0.02
		for k in mini(n, 12):
			coin_xs.append(Transform3D(Basis(Vector3.UP, k * 1.3), at + Vector3(0.0, PlayingCards.COIN_H * (k + 0.5), 0.0)))
	_stack(xs, cs, _pot_at(), pot - _pot_flying, true)
	var cf := _beat("chip_fly_s")
	for f in _chip_flights:
		if float(f.t) < 0.0:
			continue
		var k := clampf(float(f.t) / cf, 0.0, 1.0)
		var p: Vector3 = (f.from as Vector3).lerp(f.to, k) + Vector3.UP * sin(k * PI) * 0.04
		xs.append(Transform3D(Basis(), p))
		cs.append(CHIP_COLOURS[int(f.colour)])
	var mm := _chip_mm.multimesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		mm.set_instance_color(i, cs[i])
	var cm := _coin_mm.multimesh
	cm.instance_count = coin_xs.size()
	for i in coin_xs.size():
		cm.set_instance_transform(i, coin_xs[i])


func _your_dollars() -> int:
	var p := get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null
	return int(p.purse.cents / 100) if p and p.purse else 0


## `n` chips as stacks of three colours at `at` (a pile, `spread`, for the pot).
func _stack(xs: Array[Transform3D], cs: Array[Color], at: Vector3, n: int, spread := false) -> void:
	n = mini(n, STACK_MAX * 3)
	for i in n:
		var col := i % 3 if spread else mini(i / STACK_MAX, 2)
		var h := i / 3 if spread else i % STACK_MAX
		var off := Vector3(float(col) * PlayingCards.CHIP_R * 2.2, 0.0, 0.0) if not spread else Vector3(cos(col * 2.1) * 0.035, 0.0, sin(col * 2.1) * 0.035)
		xs.append(Transform3D(Basis(Vector3.UP, i * 0.7), at + off + Vector3.UP * (CHIP_H * 0.5 + h * CHIP_H)))
		cs.append(CHIP_COLOURS[col])


func _multimesh(n: String, mesh: Mesh, custom := false, colours := true) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = n
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colours
	mm.use_custom_data = custom
	mm.mesh = mesh
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = SEEN_FROM
	# The instances are in world space, it at the origin; its box the table and round it.
	mmi.top_level = true
	add_child(mmi)
	mmi.global_transform = Transform3D()
	var c := centre()
	mmi.custom_aabb = AABB(c - Vector3(1.5, 1.0, 1.5), Vector3(3.0, 2.0, 3.0))
	return mmi


## What it's doing, for the bridge and the tests.
func report() -> Dictionary:
	var ss := []
	for s in seats:
		ss.append({"id": s.id, "stack": int(stacks.get(s.id, 0)), "in": s.in, "put": int(s.put),
				"cards": (s.cards as Array).map(func(c: int) -> String: return Poker.label(c, true)),
				"hand": Poker.name(s.cards) if (s.cards as Array).size() == 5 else "", "last": String(last_move.get(s.id, "")),
				"nature": nature_of(s.id).name if s.id != YOU else "", "odds": snappedf(float((odds.get(s.id, {}) as Dictionary).get("share", -1.0)), 0.01),
				"coins": int(coins.get(s.id, 0))})
	return {"state": String(state), "stopped_by": String(stop_reason), "hands": hands, "dealer": dealer_id,
			"round": betting_round, "turn": String(seats[_turn].id) if _turn >= 0 and _turn < seats.size() else "",
			"pot": pot, "seats": ss, "wins": wins.duplicate(), "cheated": cheated, "you_in": you_in(),
			"last_winner": last_winner, "last_hand": last_hand, "cards_on_table": _cards.size(), "held": holds.keys(),
			"limit": limit(), "your_turn": your_turn(), "you_drawing": you_drawing, "you_marks": you_marks.duplicate(),
			"you_amount": you_amount, "lifted": lifted, "tells_shown": tells_shown,
			"you_cheating": you_cheating, "cheats_by_you": cheats_by_you, "last_cheat": _cheat_report(), "refused_by": _refused.duplicate(), "last_accused": last_accused.duplicate()}


func _cheat_report() -> Dictionary:
	if last_cheat.is_empty():
		return {}
	var out := last_cheat.duplicate(true)
	out.answer = String(out.answer)
	for k: String in out.chances:
		out.chances[k] = snappedf(float(out.chances[k]), 0.001)
	return out
