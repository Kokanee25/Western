class_name NoLawMurder
extends CardCheat
## No Law, beat 3 (docs/missions/no-law.md; issue #773; data config/moments/no_law_murder.json): at
## night in the saloon (saloon B's bar room since #1230), the card game going. A stranger walks in and sits in the free chair
## you're not in ("Evening. Harlan, isn't it? Sit with me a while, if you've no objection."). A minute on, Cody (one of the Baron's hired
## guns; not the red shirt, Kett, who raids Joe's camp that night; the stranger, the Baron's foreman, shot the sheriff: #905) comes in off the street already
## shouting at Earl ("Earl, you cheating son of a bitch!", Sean's note 2026-11-12: as he walks into
## the yard, not at the table); as he comes up the game stops and holds (CardGame.interrupt(&"cody",
## true)), the stranger tells you not to move, and sat at the table you're held there
## (PlayerSeat.hold: E says why). Earl's "Now, Cody, I never...", the kick of his chair out from under
## him from behind (the card cheat's walk, kick, draw and approach: CardCheat's beats on the valley's
## own Earl and chair), stands over him and shoots him where he lies (the data's `aim`: since #1057,
## Sean 2026-11-17, down through his collarbone, so he's down and bleeding, not dead; a second shot
## only if the first missed him; `aim` "head" as it was), says there's no law to save him now, holsters and walks out the way
## he came. The room's quiet the while (the folk hushed: CivilianBrain.hush) till the barman: "Jesus,
## Cody, my chair!". After: the stranger has his word, you're let go, he goes; the drifter and the
## miner leave (ValleyFolk.send_off); Earl's body stays (ValleyFolk keeps the dead). StoryState:
## nolaw.murder, nolaw.witnessed, nolaw.seen_from (table, yard, heard, away), nolaw.earl.
##
## Not sat at the table it happens all the same (you hear the shot). Cody shot down before he's done
## (you, from the yard): it ends there (`cody_down`), everyone let go. Started by ValleyFolk (its
## `_maybe_murder`: the hour, or your hands played) or the bridge's `moment no_law_murder`.
## Held (SceneHold, #1050): from the stranger's coming in, he and then Cody are the scene's, Earl's chair
## and the stranger's and Cody's next mark are kept clear, and no armed man takes Cody on unless Cody
## turns on him. Your shot, drawn gun or hit (or you on Cody's mark, in his way) breaks it: the beats
## stop where they are (`broken`), Cody (a gun: an OutlawBrain) and the stranger (a townsman's brain)
## are their own men from where they stand, and the systems play out the rest.
## The men, Cody and the stranger, are ValleyFolk's (`act` in config/valley_folk.json): built with
## the rest while the valley loads (a Studio man built in play is a long frame) and taken here.

## CardCheat's beats, played by it on our men.
const KICK_BEATS: Array[StringName] = [&"turn", &"kick", &"after_kick", &"draw", &"approach"]
## Close enough to a point on his way (m).
const ARRIVE := 0.35

var folk: ValleyFolk
var game: CardGame
var stranger: HumanBody
var stranger_chair: KitProp
var barkeep: HumanBody
## You were held in your seat (sat at the table as Cody came up).
var you_held := false
var seen_from := ""
## Sat at the table at some moment from Cody's coming in (#1529: up out of your chair to lay hands on him,
## E twice, and the night had you watching it from the yard).
var _sat_for_it := false
var shots := 0
## Why it ended (&"done", &"cody_down", &"stalled_..."): the after beats play out either way.
var end_reason := &""
## Cody's come in: from here it's the story's (`nolaw.murder` set). Over before that (no Earl, no
## Cody), nothing's written and the folk try it again a while on (review A5, #864).
var played := false
var _cody: Dictionary
var _str: Dictionary
var _route: Array[Vector3] = []
var _str_route: Array[Vector3] = []
var _str_state := &"out"
var _str_t := 0.0
var _stopped := false
var _accused := false
var _accuse_t := -100.0
var _warned := false
var _drew := false
var _shot_t := -1.0
## Since Cody went out of the yard (s; -1 before).
var _out_t := -1.0
var _barkeep_t := -1.0
var _barkeep_more := false
## The night's over and what it held let go (#1527: `night_over`).
var _night_let_go := false
var _sent := {}
var _let_go := false
var _hushed := false
## Walking off down the street after (s since; -1 not).
var _cody_going := -1.0
## The stranger's way to his chair (walked back the other way when he goes).
var _str_approach: Array[Vector3] = []
## The stranger's talk at the table still to say (table_talk), and when the next.
var _talk_q: Array = []
var _talk_t := 0.0
var _str_said_at := -100.0
## The barkeep over by Earl: since he was sent (s; -1 not), and back at his bar.
var _barkeep_go := -1.0
var _barkeep_back := false
## The scene's hold on its men (SceneHold, #1050) and why it broke (&"" if it didn't).
var scene_hold: SceneHold
var broken_by := &""
var _calm_since_break := 0.0

## Your answers that night (#1284, DESIGN §2 pillar 6; Harlan unarmed: Sean, 2026-11-30): G warns Earl
## (`shout_words`/`shouted`), E gets you up out of your chair, at Cody if he's in reach (PlayerSeat's breaker: `seat_breaker`), a
## glass thrown at him (PlayerDrink.throw). Each is answered at once in the scene's own beats (Cody turns
## on you, the stranger's word, Earl up out of his chair), moves the room's regard and is news
## (`_answered`); the beats then go on. What you did, kind -> times: for the bridge, the tests, the facts.
var did := {}
## Cody answering you (s since; -1 not): he's turned on you, the beat he was in held till he's done.
var _ans_t := -1.0
var _ans_state := &""
var _ans_up_t := -1.0
var _ans_line := ""
var _ans_aimed := false
var _shout_at := -100.0
var _stranger_spoke := false
## Lines due: [t, man, text].
var _say_q: Array = []
## The stranger's drink, set before you (s of the act's clock; -1 not due), and it (#1284: the glass you'd throw).
var _drink_t := -1.0
var drink: GlassProp
var _earl_replied := false


func begin() -> void:
	folk = get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	if folk == null:
		_note("no valley folk")
		_finish(&"no_folk")
		return
	game = folk.cards
	_cody = data.get("cody", {})
	_str = data.get("stranger", {})
	_load_clips()
	cheater = folk.folk_man(StringName(data.get("cheater", "earl")))
	var c := folk.props.get("chair_" + String(data.get("chair", "w"))) as KitProp
	if cheater == null or not cheater.physiology.alive or c == null or c.loose:
		_note("Earl isn't at the table")
		_finish(&"no_earl")
		return
	_take_chair(c)
	barkeep = folk.folk_man(StringName(data.get("barkeep", "barkeep")))
	folk.murder = self
	add_to_group(&"shout_takers")
	_start_stranger()
	state = &"stranger"


# --- Where --------------------------------------------------------------------------------------

## The folk's places named, as points; a name that isn't one is an error (#864), left out.
func _points(names: Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for n: String in names:
		if folk.places.has(StringName(n)):
			out.append(folk.places.at(StringName(n)))
		else:
			push_error("NoLawMurder: no place '%s' among the valley folk's" % n)
	return out


## A point of the set ([x, z] on saloon B's floor in its space, #1230; [a, b] on the set's lot in a
## valley without it).
func _lot(ab: Array) -> Vector3:
	var st: Dictionary = folk.data.set
	if folk.halls.has(String(st.get("hall", ""))):
		return folk.hall_point(String(st.hall), [float(ab[0]), float(st.get("floor", 0.95)), float(ab[1])])
	return folk.lot_point(String(st.lot), float(ab[0]), float(ab[1]))


## Behind a chair (its back), on the way in to sit in it.
func _behind(c: KitProp) -> Vector3:
	var p := Seating.spot(c) - c.global_basis.z * 0.75
	p.y = folk.floor_under(p.x, p.z, c.global_position.y)
	return p


## The stranger's talk at the table once he's sat, you at it (docs/scripts/no_law.json scene table):
## the drink he stands you, what he's heard of you and the sheriff (sheriff.care), and his word on
## the sheriff. His question (table.asks: a nod or shake, nolaw.told_stranger) isn't built: #1057.
func table_talk() -> Array:
	var care := String(StoryState.get_fact("sheriff.care", ""))
	var q: Array = ["table_drink"]
	if care in ["good", "poor"]:
		q.append("table_talk")
	elif care.begins_with("left"):  # the road's "left him"
		q.append("table_talk_left")
	q.append("table_good_man")
	return q


func _talk_gap(text: String) -> float:
	return maxf(float(_str.get("talk_gap_s", 2.4)), float(text.length()) / float(_str.get("cps", 13.0)) + 1.0)


## The whiskey he stood you ("What'll you take? ... I asked you."), set on the felt before your chair: yours
## to drink, or to throw (#1284). A stand-in for the barkeep bringing it over (the night's scene holds him).
func _your_drink() -> void:
	var p := player()
	if not _you_at_table() or folk.service == null or game == null or (drink != null and is_instance_valid(drink)):
		return
	var c := game.centre()
	var mine := Seating.spot(p.seat.chair) - c
	mine.y = 0.0
	drink = folk.service.give_glass(c + mine * float(_str.get("drink_in", 0.6)), p)
	if drink != null:
		_note("your whiskey set before you")


## You're sat at the card table (one of its chairs).
func _you_at_table() -> bool:
	var p := player()
	return p != null and p.seat != null and p.seat.seated() and game != null and game.chairs.has(p.seat.chair)


# --- The stranger ---------------------------------------------------------------------------------

## The free chair he takes (the first of his `chairs` nobody's in), or null.
func _stranger_chair() -> KitProp:
	for k: String in _str.get("chairs", ["s", "n"]):
		var c := folk.props.get("chair_" + k) as KitProp
		if c != null and not c.loose and c.seated == null:
			return c
	return null


func _start_stranger() -> void:
	stranger_chair = _stranger_chair()
	var way := _points(_str.get("in", []))
	_str_approach.clear()
	if stranger_chair:
		var k := String(stranger_chair.get_meta(&"compass", String(stranger_chair.name).get_slice("_", 1)))
		for ab: Array in (_str.get("approach", {}) as Dictionary).get(k, []):
			_str_approach.append(_lot(ab))
	way.append_array(_str_approach)
	var end := _behind(stranger_chair) if stranger_chair else _lot(_str.get("stand", [14.6, 5.6]))
	way.append(end)
	Events.deed.connect(_on_deed)
	stranger = folk.take(StringName(_str.get("id", "stranger")), way[0], way[1] if way.size() > 1 else end)
	if stranger == null:
		_note("no stranger")
		_str_state = &"gone"
		return
	way.pop_front()
	_str_route = way
	_str_state = &"walk"
	_note("the stranger comes in")
	_claim_hold()


## The quiet zone round the table (`hold_m`), the stranger the first of its cast, Earl's chair and his.
func _claim_hold() -> void:
	scene_hold = SceneHold.claim(self, {"label": &"no_law_murder", "cast": [stranger],
			"centre": game.centre() if game else chair.global_position, "radius": float(data.get("hold_m", 7.0)),
			"chairs": [chair, stranger_chair] if stranger_chair else [chair],
			# Harlan's unarmed that night (#1284): your hands on Cody, or a glass at him, are the scene's to
			# answer (`_on_deed`), not a break; your shot or a drawn gun (a game that gave you one) still is.
			"breaks": [&"shot", &"draw"], "answers": [&"shove", &"kick", &"kick_down", &"hit", &"throw", &"throw_at"]})
	scene_hold.broken.connect(_on_hold_broken)


## Broken by you: the beats stop where they are and the men are their own (their brains: SceneHold).
func _on_hold_broken(why: StringName) -> void:
	broken_by = why
	_note("the hold's broken (%s): it's theirs now" % why)
	if stranger != null and is_instance_valid(stranger) and _str_state not in [&"gone"]:
		if stranger_chair != null and is_instance_valid(stranger_chair) and stranger_chair.seated == stranger:
			Seating.stand_up(stranger, stranger_chair)
		_str_state = &"free"
	_cody_going = -1.0
	if state != &"after" and not done:
		_end(&"broken")


func _stranger_step(delta: float) -> void:
	if stranger == null or not is_instance_valid(stranger) or _str_state == &"gone":
		return
	stranger.wake()
	_str_t += delta
	match _str_state:
		&"walk":
			if _walk_way(stranger, _str_route, float(_str.get("walk_speed", 1.2)), delta):
				_str_state = &"sit"
				_str_t = 0.0
		&"sit":
			if stranger_chair == null or not is_instance_valid(stranger_chair) or stranger_chair.loose \
					or (stranger_chair.seated != null and stranger_chair.seated != stranger):
				stranger_chair = _stranger_chair()
				if scene_hold and stranger_chair:
					scene_hold.add_chair(stranger_chair)
			if stranger_chair != null and Seating.sit_step(stranger, stranger_chair, delta):
				_str_state = &"sat"
				_str_t = 0.0
				_note("the stranger sits in %s" % stranger_chair.name)
				if state == &"stranger":
					var first := line("stranger_sit")
					speak(stranger, first)  # (not once Cody's in: the playtest heard it after his warning)
					_talk_q = table_talk() if _you_at_table() else []
					_talk_t = t + _talk_gap(first)
			elif stranger_chair == null or _str_t > float(_str.get("sit_timeout_s", 20.0)):
				# No chair to be had: he stands by the table.
				_str_state = &"sat"
				_str_t = 0.0
				stranger.set_pose(&"stand")
				_note("the stranger stands by")
		&"sat":
			if state == &"stranger" and not _talk_q.is_empty() and t >= _talk_t and _you_at_table() and stranger.physiology.is_conscious():
				var beat := String(_talk_q.pop_front())
				var said := line(beat)
				speak(stranger, said)
				_talk_t = t + _talk_gap(said)
				if beat == "table_drink":
					_drink_t = t + float(_str.get("drink_s", 3.0))
			if _drink_t >= 0.0 and t >= _drink_t:
				_drink_t = -1.0
				_your_drink()
			if stranger_chair != null and is_instance_valid(stranger_chair) and stranger_chair.seated == stranger:
				Seating.sit_step(stranger, stranger_chair, delta)
			elif not stranger.limp:
				stranger.set_pose(&"stand")
				if game:
					stranger.face(game.centre() + Vector3.UP * 0.6)
		&"leave":
			if _walk_off(stranger, _str_route, float(_str.get("walk_speed", 1.2)), delta, _str_t):
				folk.release(StringName(_str.get("id", "stranger")))
				stranger = null
				_str_state = &"gone"
				_note("the stranger's gone")


## Cody's way out: his `out` places, then `off` on from the last (down Main Street).
func _way_out() -> Array[Vector3]:
	var way := _points(_cody.get("out", []))
	var off: Array = _cody.get("off", [0.0, 0.0])
	if not way.is_empty():
		var end := way[way.size() - 1] + Vector3(float(off[0]), 0.0, float(off[1]))
		end.y = folk.ground(end.x, end.z)
		way.append(end)
	return way


## Up and out the way Cody went.
func _stranger_leaves() -> void:
	if stranger == null or not is_instance_valid(stranger) or _str_state in [&"leave", &"gone"]:
		return
	if stranger_chair != null and is_instance_valid(stranger_chair) and stranger_chair.seated == stranger:
		Seating.stand_up(stranger, stranger_chair)
	stranger.set_pose(&"stand")
	_str_route.clear()
	for i in range(_str_approach.size() - 1, -1, -1):
		_str_route.append(_str_approach[i])
	_str_route.append_array(_way_out())
	_str_state = &"leave"
	_str_t = 0.0
	_note("the stranger gets up and goes")


## Out of the yard by `way`, then on away from the table: true once he can go (well clear and out of
## your sight, or far off, or a minute on: then he's taken out of the world).
func _walk_off(man: HumanBody, way: Array[Vector3], speed: float, delta: float, walking_s: float) -> bool:
	var p := player()
	var from_you := man.global_position.distance_to(p.global_position) if p else INF
	if (from_you > float(_cody.get("gone_m", 30.0)) and not _in_your_sight(man.global_position)) or walking_s > 240.0:
		return true
	if _walk_way(man, way, speed, delta):
		# His way walked and you still on him (following): on down the street the same way. You
		# saw which way he went (S10: at the camp you'll know it already, No Justice step 2).
		if man == victim and not StoryState.has_fact("nolaw.followed"):
			fact("nolaw.followed", true)
		var off: Array = _cody.get("off", [1.0, 0.0])
		var on := Vector3(float(off[0]), 0.0, float(off[1])).normalized()
		man.set_pose(&"stand")
		man.walk_to(man.global_position + on * 4.0, speed, delta)
	return false


## In front of you and near enough to see (a man going out of sight is let go).
func _in_your_sight(at: Vector3) -> bool:
	var p := player()
	if p == null:
		return false
	var to := at - p.global_position
	var fwd := p.get_forward()
	return to.length() < 60.0 and fwd.dot(to.normalized()) > 0.2


## A gun drawn on the stranger or "Drop it!" at him: he looks at you (his gun lines cut, #1362). Your hands
## on Cody or a glass at him (#1284): he answers it (`_cody_answers`).
func _on_deed(actor: Node, kind: StringName, target: Node, _at: Vector3) -> void:
	if actor is Player and victim != null and is_instance_valid(victim) and target == victim \
			and kind in [&"shove", &"kick", &"kick_down", &"hit", &"throw", &"throw_at"]:
		_cody_answers(kind)
	if stranger == null or not is_instance_valid(stranger) or actor == stranger or not actor is Player:
		return
	if kind not in [&"aim_at", &"shout", &"draw"] or (target != stranger and kind != &"draw"):
		return
	if kind == &"draw" and (actor as Node3D).global_position.distance_to(stranger.global_position) > 6.0:
		return
	if t - _str_said_at < 4.0 or not stranger.physiology.is_conscious():
		return
	_str_said_at = t
	# He looks at you and says nothing (Sean, 2026-11-23, #1362: his three gun lines cut; what he
	# says at a gun is written with the scene where it happens).
	stranger.face((actor as Node3D).global_position + Vector3.UP * 1.5)


## The barkeep comes round to Earl's body, says his piece there, gathers the cards; back to his bar
## a while on (#773's playtest: nobody went to the body, the dead game stayed on the felt).
func _barkeep_step(delta: float) -> void:
	if _barkeep_go < 0.0 or _barkeep_back or barkeep == null or not is_instance_valid(barkeep) or cheater == null or not is_instance_valid(cheater):
		return
	_barkeep_go += delta
	var brain := barkeep.get_node_or_null(^"Brain") as CivilianBrain
	if brain == null:
		return
	var after: Dictionary = data.get("after", {})
	var body := (cheater.parts[&"pelvis"] as Node3D).global_position
	if not _barkeep_more:
		var flat := barkeep.global_position - body
		flat.y = 0.0
		if flat.length() < 1.6 or _barkeep_go > float(after.get("barkeep_more_s", 20.0)):
			_barkeep_more = true
			barkeep.face(body)
			if barkeep.physiology.is_conscious():
				speak(barkeep, line("barkeep_more"))
			if game:
				game._clear_table()  # he gathers up the cards
			_note("the barkeep by Earl")
	elif _barkeep_go > float(after.get("barkeep_more_s", 20.0)) + float(after.get("watch_s", 30.0)):
		_barkeep_back = true
		var p := folk._person(&"barkeep")
		if not p.is_empty():
			var pf := folk.post_of(p)
			brain.go_to(pf[0], pf[1])
		_note("the barkeep back to his bar")


## Send the barkeep over to Earl.
func _barkeep_to_body() -> void:
	if _barkeep_go >= 0.0 or _barkeep_more:
		return
	var brain := barkeep.get_node_or_null(^"Brain") as CivilianBrain if barkeep != null and is_instance_valid(barkeep) else null
	if brain == null or not barkeep.physiology.is_conscious() or cheater == null or not is_instance_valid(cheater):
		_barkeep_more = true  # no barkeep to go (shot, gone): nothing waits on him
		return
	var body := (cheater.parts[&"pelvis"] as Node3D).global_position
	var from := barkeep.global_position - body
	from.y = 0.0
	var spot := body + from.normalized() * 1.0
	spot.y = folk.floor_under(spot.x, spot.z, barkeep.global_position.y) + 0.05
	brain.go_to(spot, body)
	_barkeep_go = 0.0
	_note("the barkeep goes to Earl")


## Walk `man` along `way` (popping each point as he gets to it): true once he's at the end.
func _walk_way(man: HumanBody, way: Array[Vector3], speed: float, delta: float) -> bool:
	while not way.is_empty():
		var flat := way[0] - man.global_position
		flat.y = 0.0
		if flat.length() > ARRIVE:
			break
		way.pop_front()
	if way.is_empty():
		return true
	man.set_pose(&"stand")
	man.walk_to(way[0], speed, delta)
	return false


# --- The beats -----------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if done:
		# Over (the facts set): Cody and the stranger still walking off till they're gone; the night's
		# over at dawn (#1527): what's still held let go.
		t += delta
		if not _night_let_go and folk != null and is_instance_valid(folk):
			var no: Array = data.get("night_over", [5.0, 18.0])
			if TownBarks.in_hours(folk.hour(), float(no[0]), float(no[1])):
				night_over()
				return
		_say_step()
		_stranger_step(delta)
		_cody_walks(delta)
		_barkeep_step(delta)
		return
	for m: HumanBody in [cheater, victim, stranger]:
		if m != null and is_instance_valid(m):
			m.wake()  # full ticks while it plays, however far off you are (PeopleTick's bands)
	_stranger_step(delta)
	_say_step()
	if _ans_t >= 0.0 and state != &"after":
		t += delta
		_answer_step(delta)
		return
	card_step(delta)
	if played and not _sat_for_it and _you_at_table():
		_sat_for_it = true
	if scene_hold and scene_hold.on and victim != null and state in [&"come", &"turn", &"kick", &"after_kick", &"draw", &"approach"]:
		scene_hold.set_marks([_target] if _target != Vector3.ZERO else [])  # Cody's next mark kept clear
	if _stopped and not _warned and state != &"after" and t - _accuse_t > float(_cody.get("warn_after_s", 1.8)):
		_warn()
	if state == &"after":
		t += delta
		state_t += delta
		_after_step(delta)
		return
	if victim != null and is_instance_valid(victim) and (victim.limp or not victim.physiology.alive):
		_note("Cody's down")
		_end(&"cody_down")
		return
	if state in KICK_BEATS:
		if not _drew and victim.held_gun != null and not victim.gun_holstered:
			_drew = true
			Events.deed.emit(victim, &"draw", null, victim.global_position)
		super(delta)
		return
	t += delta
	state_t += delta
	if cheater != null and is_instance_valid(cheater) and cheater.limp and _fell_t >= 0.0:
		cheater.rise_ok = false
		cheater.keep_down = true
	match state:
		&"stranger":
			# (#1874, 3.1) In the room and not sat down with him: after his stall, "The chair's for you."
			var standing := _str_state == &"sat" and not _you_at_table() and _you_in_room() and stranger != null \
					and is_instance_valid(stranger) and stranger.physiology.is_conscious()
			if agains.due("sit", standing, t, float((data.get("again_s", {}) as Dictionary).get("sit", 20.0))):
				var again_line := line("stranger_sit_again")
				speak(stranger, again_line)
				_note("again: sit")
				_talk_t = t + _talk_gap(again_line)
			var waiting_on_you := standing and not agains.was_said("sit")
			var talked := ((_talk_q.is_empty() and t >= _talk_t) or not _you_at_table()) and not waiting_on_you
			if _str_state in [&"sat", &"gone"] and ((_str_t > float(_cody.get("after_s", 3.0)) and talked) or _str_state == &"gone"):
				_cody_in()
			elif state_t > 60.0:
				_cody_in()
		&"come":
			_come(delta)
		&"stand_over":
			_stand_over()
		&"shot":
			if _again() and state_t > float(_cody.get("second_shot_s", 0.7)):
				if not _held_by_line():
					_shoot_head()
					state_t = 0.0
			elif state_t > float(_cody.get("after_shot_s", 0.9)):
				_go(&"gloat")
		&"gloat":
			if state_t > float(_cody.get("leave_s", 1.6)):
				victim.stop_clip()
				victim.set_pose(&"stand")
				victim.holster_gun()
				_route = _way_out()
				_note("Cody walks out")
				_go(&"leave")
		&"leave":
			_leave(delta)


## Cody in off the street, by his way in.
func _cody_in() -> void:
	var way := _points(_cody.get("in", []))
	if way.is_empty():
		way.append(_lot([5.2, -2.0]))
	victim = folk.take(StringName(_cody.get("id", "cody")), way[0], cheater.global_position)
	if victim == null:
		_note("no Cody")
		_end(&"no_cody")
		return
	way.pop_front()
	_route = way
	_watch_men()
	if scene_hold and scene_hold.on:
		scene_hold.add_cast(victim)
	played = true
	fact("nolaw.murder", "begun")
	_note("Cody comes in")
	# Shouting at Earl as he comes into the yard (Sean, 2026-11-12), not once he's at the table.
	_accused = true
	_accuse_t = t
	speak(victim, line("accuse"))
	_note("Cody accuses Earl")
	_go(&"come")


func _come(delta: float) -> void:
	var to_table := victim.global_position.distance_to(game.centre()) if game else INF
	if not _stopped and to_table < float(_cody.get("stop_m", 6.0)):
		_stop_all()
	if not _route.is_empty():
		if _walk(delta, _route[0], float(data.get("walk_speed", 1.6))):
			_route.pop_front()
		return
	# Earl out of his chair already (the game broke up, a shot of yours): no kick, straight to it.
	if chair.seated != cheater or cheater.limp:
		_stop_all()
		victim.stop_clip()
		_go(&"draw")
		return
	_target = _kick_spot()
	if _walk(delta, _target, float(data.get("walk_speed", 1.6))) or state_t > 20.0:
		victim.stop_clip()
		if not _stopped:
			_stop_all()
		if not _earl_replied:  # (once: not again after Cody's turned on you and come back to it)
			_earl_replied = true
			speak(cheater, line("earl_reply"))
		_go(&"turn")


## The game held, you held in your seat, the stranger's warning, the room quiet.
func _stop_all() -> void:
	if _stopped:
		return
	_stopped = true
	if game:
		game.interrupt(&"cody", true)
	if _you_at_table():
		player().seat.hold(&"cody", String(data.get("hold_why", "Sit still.")), seat_breaker)
		you_held = true
	if t - _accuse_t > float(_cody.get("warn_after_s", 1.8)):
		_warn()  # (else in a moment: his shout's still in the air)
	_hush(120.0)
	_hushed = true
	_note("the game stops; you're held: %s" % you_held)


## The stranger's hand on your arm: "Don't move, friend." (once).
func _warn() -> void:
	if _warned:
		return
	_warned = true
	if stranger != null and is_instance_valid(stranger):
		speak(stranger, line("stranger_warn"))


## Every folk man quiet for `s` (CivilianBrain.hush).
func _hush(s: float) -> void:
	for m: Variant in folk.people.values():
		if m is HumanBody and is_instance_valid(m):
			var b := (m as HumanBody).get_node_or_null(^"Brain") as CivilianBrain
			if b:
				b.hush(s)


var _gloated := false


func _stand_over() -> void:
	var head := (cheater.parts[&"head"] as Node3D).global_position
	victim.face(head)
	victim.set_pose(&"aim")
	# His word over Earl comes before the shot (Sean, 2026-11-29, #1362: "14 comes before 13").
	if not _gloated:
		_gloated = true
		speak(victim, line("gloat"), cheater)  # (to Earl: not over a dead man, #2080)
		_note("Cody: no law")
	if state_t > float(_cody.get("aim_s", 0.6)) + float(_cody.get("gloat_s", 2.6)):
		if _held_by_line():
			return
		_shoot_head()
		seen_from = _seen_from()
		fact("nolaw.murder", "earl")
		fact("nolaw.seen_from", seen_from)
		fact("nolaw.witnessed", seen_from in ["table", "yard"])
		_go(&"shot")


## Another ball? Aimed at his head (the data's `aim` "head"): while he lives, up to three. Aimed
## where it is now (Sean, 2026-11-17, #1057: Earl's down and bleeding, not shot dead), only if the
## first didn't go into him at all: what it did is the body's.
func _again() -> bool:
	if cheater == null or not is_instance_valid(cheater) or not cheater.physiology.alive or shots >= 3:
		return false
	if _aim_id() == &"head":
		return true
	return cheater.wounds.is_empty()


## Where Cody aims: the data's `aim` (an anatomy structure's id; "head" for the head's middle).
func _aim_id() -> StringName:
	return StringName(String(_cody.get("aim", "head")))


## The world point he aims at: the structure's middle where Earl lies now (its segment's part).
func _aim_point() -> Vector3:
	var id := _aim_id()
	var st := cheater.anatomy.structure(id) if id != &"head" else {}
	if st.is_empty() or not st.has("a") or not st.has("b"):
		return (cheater.parts[&"head"] as Node3D).global_position
	var seg := StringName(String(st.segment))
	var part := cheater.parts.get(seg) as Node3D
	if part == null:
		return (cheater.parts[&"head"] as Node3D).global_position
	var mid := ((st.a as Vector3) + (st.b as Vector3)) * 0.5
	return part.global_transform * (mid - cheater.anatomy.segment_center(seg))


## The barkeep's said there's nobody to fetch (or there's no barkeep to say it): the carry may start.
func fetch_said() -> bool:
	return _barkeep_more


## The man in Cody's way when he last held his fire (#1775), and when he last told him so (`t`, s).
var in_the_way: Node3D
var _way_said_t := -INF


## Someone living other than Earl on the line from Cody's muzzle to where he aims (#1775, Sean's A with a
## warning): he holds his fire and says so ("Out of the way.", again every `way_bark_s`), and fires only
## once the line is clear. He never shoots through you or anyone else to get at Earl.
func _held_by_line() -> bool:
	var gun := victim.held_gun as RevolverModel if victim != null and is_instance_valid(victim) else null
	if gun == null:
		return false
	var who := _in_line(gun.muzzle.global_position, _aim_point())
	if who != in_the_way:
		in_the_way = who
		if who != null:
			_note("Cody holds his fire: %s in his line" % who.name)
	if who == null:
		return false
	victim.face(who.global_position)
	if t - _way_said_t >= float(_cody.get("way_bark_s", 4.0)):
		_way_said_t = t
		speak(victim, line("out_of_way"))
	return true


## The first living man (or you) on the segment from `origin` to `aim`, Earl and Cody aside; null if none.
## Walls, furniture and the dead are `_clear_to_head`'s business, not this.
func _in_line(origin: Vector3, aim: Vector3) -> Node3D:
	var space := World.space(cheater)
	if space == null:
		return null
	var seen: Array[RID] = []
	for sid: StringName in victim.parts:
		seen.append((victim.parts[sid] as CollisionObject3D).get_rid())
	PartsSync.along(origin, aim)
	for i in 24:
		var q := PhysicsRayQueryParameters3D.create(origin, aim, Layers.BULLETS)
		q.exclude = seen
		q.hit_from_inside = true  # (his muzzle in a man pressed up against him: that man's in his line too)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return null
		var c := hit.collider as CollisionObject3D
		if c == null:
			return null
		seen.append(c.get_rid())
		if not c.has_meta(&"human_body"):
			continue
		var person: Node = c.get_meta(&"human_body")
		var man: Node = person.get(&"player") if person is PlayerWounds else person
		if man == cheater or man == victim or not man is Node3D:
			continue
		var alive: bool = (person as PlayerWounds).physiology.alive if person is PlayerWounds else (man as HumanBody).physiology.alive
		if alive:
			return man as Node3D
	return null


## Cody's ball from his muzzle into Earl (a real shot: Ballistics, the sound, the smoke, the flash,
## Events.shot_fired), as OutlawBrain fires his; at his head, or where `aim` says.
func _shoot_head() -> void:
	var ballistics := get_tree().get_first_node_in_group(&"ballistics") as Ballistics
	var gun := victim.held_gun as RevolverModel
	if ballistics == null or gun == null:
		_note("no gun or no ballistics")
		return
	var head := _aim_point()
	var origin := gun.muzzle.global_position
	var exclude: Array[RID] = []
	for sid: StringName in victim.parts:
		exclude.append((victim.parts[sid] as CollisionObject3D).get_rid())
	if victim.hat_body != null:
		exclude.append(victim.hat_body.get_rid())
	var dir := (head - origin).normalized()
	_clear_to_head(origin, head, exclude, _aim_part())
	var t_rev: RevolverTuning = load("res://config/revolver.tres")
	var bullet := ballistics.fire(origin, dir, t_rev.muzzle_velocity, t_rev.bullet_mass, t_rev.bullet_diameter, exclude)
	bullet.form = t_rev.form_factor
	bullet.shooter = victim
	var world := ballistics.get_parent()
	GunSmoke.spawn(world, origin, dir)
	ImpactEffects.muzzle_flash(world, origin)
	if GameAudio.enabled():
		GameAudio.gunshot(victim, origin)
	Events.shot_fired.emit(origin, dir, victim)
	Events.deed.emit(victim, &"shoot_at", cheater, origin)
	shots += 1
	_shot_t = t
	_note("Cody shoots Earl (%s, %d)" % [_aim_id(), shots])


## What lies on the ball's line from his muzzle short of Earl's head is let through (`exclude`): the
## pieces of the chair Earl went over with, and Earl's own neck, arm or shoulder when Cody stands
## at his feet. He's stood over a man on the floor with the muzzle a pace from his head: the beat
## is that he doesn't miss, and how Earl's ragdoll came to lie mustn't decide the story. Measured
## (#925, 16 murders in fresh valleys): 2 left Earl alive after all three shots, one with every
## ball in a chair leg lying over his face, one with every ball in his neck. A wall or the table
## in the way isn't let through (it's left in, and the shot is what it is).
func _clear_to_head(origin: Vector3, head: Vector3, exclude: Array[RID], aimed: CollisionObject3D = null) -> void:
	var space := World.space(cheater)
	if space == null:
		return
	var head_part := aimed if aimed != null else cheater.parts[&"head"] as CollisionObject3D
	var own: Array = cheater.parts.values()
	# The whole line to the aim point, through the aimed part too (#1529's CI red: Earl lying with his chest
	# toward the gun, the ray met the chest's face first and stopped there, and the ball went into a chair leg
	# lying over him, short of the aim point but past the chest's face): the aimed part is passed for the
	# look only (`seen`), never left out of the ball's way.
	var seen: Array[RID] = exclude.duplicate()
	for i in 24:
		PartsSync.along(origin, head)
		var q := PhysicsRayQueryParameters3D.create(origin, head, Layers.BULLETS)
		q.exclude = seen
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return
		if hit.collider == head_part:
			seen.append((head_part as CollisionObject3D).get_rid())
			continue
		var c := hit.collider as CollisionObject3D
		if c == null or not (c is RigidBody3D or own.has(c)):
			# (something standing: a loose piece at rest is still a RigidBody3D, frozen). Noted: the shot is
			# what it is, and a test that finds Earl unhurt says what stood in the way.
			_note("the ball's line to Earl: %s in the way" % (String(hit.collider.get_path()) if hit.collider is Node else "?"))
			return
		seen.append(c.get_rid())
		exclude.append(c.get_rid())


## The part he aims into (its segment's).
func _aim_part() -> CollisionObject3D:
	var st := cheater.anatomy.structure(_aim_id()) if _aim_id() != &"head" else {}
	var seg := StringName(String(st.get("segment", "head")))
	return cheater.parts.get(seg, cheater.parts[&"head"]) as CollisionObject3D


## Where you were for it: sat at the table, in the yard with it in front of you, in earshot, away.
func _seen_from() -> String:
	if _you_at_table():
		return "table"
	var p := player()
	if p == null:
		return "away"
	var seen: Dictionary = data.get("seen", {})
	var at := (cheater.parts[&"head"] as Node3D).global_position
	var d := p.global_position.distance_to(at)
	# Up out of your chair at the table once Cody came in (to lay hands on him, to step between): you were
	# at the table for it, while you stay by it (`seen.table_m`, 8 m: the bar room).
	if _sat_for_it and d < float(seen.get("table_m", 8.0)):
		return "table"
	var to := at - p.global_position
	to.y = 0.0
	var fwd := p.get_forward()
	fwd.y = 0.0
	if d < float(seen.get("saw_m", 25.0)) and fwd.normalized().dot(to.normalized()) > 0.0:
		return "yard"
	if d < float(seen.get("heard_m", 400.0)):
		return "heard"
	return "away"


func _leave(delta: float) -> void:
	if _barkeep_t < 0.0 and state_t > 1.6:
		_barkeep_t = t
		if barkeep != null and is_instance_valid(barkeep) and barkeep.physiology.is_conscious():
			speak(barkeep, line("barkeep"))
			_note("the barkeep: my chair")
		_hush(float(data.get("hush_s", 3.0)))
	# Out of the yard (his way out walked): the after beats start, he walks on till he's gone.
	if _walk_way(victim, _route, float(data.get("walk_speed", 1.6)), delta) or _route.size() <= 2 or state_t > 30.0:
		_cody_going = 0.0
		_note("Cody's out of the yard")
		_end(&"done")


## Ends the beats (CardCheat's stalls too): the after beats play out from here.
func _end(s: StringName) -> void:
	end_reason = s
	_note("ends: %s" % s)
	if scene_hold and scene_hold.on:
		# The beat's over: its marks and chairs are anyone's; its men stay held till they're gone.
		scene_hold.set_marks([])
		scene_hold.chairs.clear()
		if s != &"done" and s != &"broken":
			scene_hold.release(s)
	if s != &"done":
		# Cut short (Cody shot down, a stall): nobody's held any longer.
		_release_you()
		if _hushed:
			_hush(0.0)
		if victim != null and is_instance_valid(victim) and victim.physiology.alive and not victim.limp:
			victim.set_pose(&"stand")
	_out_t = 0.0
	_go(&"after")


## Cody off down the street once he's out of the yard, till he's gone.
func _cody_walks(delta: float) -> void:
	_cody_after_break(delta)
	if _cody_going < 0.0 or victim == null or not is_instance_valid(victim):
		return
	var b := victim.get_node_or_null(^"Brain") as OutlawBrain
	if b != null and (b.mood != OutlawBrain.Mood.CALM or b.target != null):
		# It's come to a fight (or he's running) on his way out: that's his brain's, not the walk's.
		b.held = false
		_cody_going = -1.0
		_calm_since_break = 0.0
		return
	victim.wake()
	_cody_going += delta
	if victim.limp or not victim.physiology.alive:
		_cody_going = -1.0  # shot down on his way: he lies there
	elif _walk_off(victim, _route, float(data.get("walk_speed", 1.6)), delta, _cody_going):
		folk.release(StringName(_cody.get("id", "cody")))
		victim = null
		_cody_going = -1.0
		_note("Cody's gone")


## The hold broken, Cody's his own man (an OutlawBrain), but a hired gun with nothing to fight just
## stood over Earl (the playtest, 2026-11-17: "Help you?" and 40 s of nothing). Calm this long after
## it, nobody to fight, he goes the way he came: his walk out, his brain `held` while he walks it
## (a fight is still his: `_cody_walks` lets go of him the moment one starts).
func _cody_after_break(delta: float) -> void:
	if broken_by == &"" or _cody_going >= 0.0 or victim == null or not is_instance_valid(victim) \
			or victim.limp or not victim.physiology.alive:
		return
	var b := victim.get_node_or_null(^"Brain") as OutlawBrain
	if b == null or b.mood != OutlawBrain.Mood.CALM or b.target != null:
		_calm_since_break = 0.0
		return
	_calm_since_break += delta
	if _calm_since_break < float(_cody.get("calm_leave_s", 6.0)):
		return
	if not victim.gun_holstered:
		victim.holster_gun()
	b.held = true
	_route = _way_out()
	_cody_going = 0.0
	_note("Cody, let be, walks out")


func _release_you() -> void:
	if _let_go:
		return
	_let_go = true
	if played:
		fact("nolaw.up", true)  # (#1944: what's to do with Earl waits till you're let up, the notebook's)
	var p := player()
	if p != null and p.seat != null:
		p.seat.let_go(&"cody")
		if p.seat.seated():
			# (#2001: E took the glass before you first, then stood you holding it: Earl's down, up's first)
			p.seat.up_first = true
			prompt("E: stand up", 2.0)


## After Cody's out: the stranger's going (no word: #1362), you let go, the drifter and miner off, the
## barkeep again; then it's done (the facts set).
func _after_step(delta: float) -> void:
	if victim != null and is_instance_valid(victim) and end_reason not in [&"done", &"broken"] and victim.physiology.alive and not victim.limp:
		victim.set_pose(&"stand")
	_cody_walks(delta)
	if _barkeep_t >= 0.0 and t - _barkeep_t > float((data.get("after", {}) as Dictionary).get("to_body_s", 3.0)):
		_barkeep_to_body()
	_barkeep_step(delta)
	var leave_s := float(_str.get("leave_s", 4.0))
	if state_t > leave_s and _str_state in [&"sat", &"walk", &"sit"]:
		# He goes without a word (Sean, 2026-11-27, #1362: `after.word` cut; the hand on your
		# shoulder he leaves with isn't built).
		_release_you()
		_stranger_leaves()
	if end_reason == &"done":
		for id: String in (data.get("after", {}) as Dictionary).get("leave", {}):
			if not _sent.has(id) and state_t > float(data.after.leave[id]):
				_sent[id] = true
				folk.send_off(StringName(id))
				_note("%s leaves" % id)
	var left_all := end_reason != &"done" or _sent.size() >= ((data.get("after", {}) as Dictionary).get("leave", {}) as Dictionary).size()
	var str_off := _str_state in [&"leave", &"gone"] or (_str_state == &"free" and state_t > leave_s)
	if str_off and left_all and (_barkeep_more or _barkeep_t < 0.0):
		_release_you()
		if scene_hold and scene_hold.on:
			scene_hold.release()
		if played:
			# Broken after Earl's shot, it was done all the same (the morning after follows).
			var earl_dead := cheater != null and is_instance_valid(cheater) and not cheater.physiology.alive
			var how := "done" if end_reason == &"done" or (end_reason == &"broken" and earl_dead) else String(end_reason)
			fact("nolaw.murder", how)
			if broken_by != &"":
				fact("nolaw.hold_broken", String(broken_by))
			if you_held and did.is_empty() and end_reason == &"done":
				# Sat still at the table while Cody shot Earl (#1060's playtest: never mentioned again).
				_answered(&"sat_still", null)
			fact("nolaw.earl", "dead" if cheater != null and is_instance_valid(cheater) and not cheater.physiology.alive else "alive")
			if shots > 0 and cheater != null and is_instance_valid(cheater) and cheater.physiology.alive and not StoryState.has_fact("nolaw.carry"):
				fact("nolaw.carry", "due")  # (#1944's replay: shot and breathing, the carry's to come: the night's not over)
		_finish(end_reason)


# --- Your answers (#1284) -------------------------------------------------------------------------

## Cody's in and Earl not yet shot: there's something to do.
func _live_for_you() -> bool:
	return played and not done and shots == 0 and state in [&"come", &"turn", &"kick", &"after_kick", &"draw", &"approach", &"stand_over"] \
			and victim != null and is_instance_valid(victim) and cheater != null and is_instance_valid(cheater)


## In the room with it (the shout's reach).
func _you_in_room() -> bool:
	var p := player()
	return p != null and game != null and p.global_position.distance_to(game.centre()) < float(_ans().get("shout_m", 12.0))


func _ans() -> Dictionary:
	return data.get("answers", {})


## G now (PlayerWounds, the group `shout_takers`): your warning to Earl, then your word at Cody; "" if
## there's nothing for it (G is the table's, or whatever else it's for).
func shout_words(_p: Node) -> String:
	if not _live_for_you() or not _you_in_room():
		return ""
	return line("warn_again") if did.has(&"warned_earl") else line("warn_shout")


## You shouted (`shout_words`): Earl hears it (out of his chair, if he's still in it and Cody's not at the
## kick yet), Cody turns his eye on you, the room looks round; regard and the news.
func shouted(p: Node) -> void:
	if not _live_for_you():
		return
	var first := not did.has(&"warned_earl")
	did[&"warned_earl"] = int(did.get(&"warned_earl", 0)) + 1
	Events.deed.emit(p, &"warn", cheater, (p as Node3D).global_position)
	if t - _shout_at < 3.0:
		return
	_shout_at = t
	if first and chair != null and is_instance_valid(chair) and chair.seated == cheater and state in [&"come", &"turn"]:
		# Earl hears it: up out of his chair and round to Cody. No kick now; Cody draws on him standing.
		Seating.stand_up(cheater, chair)
		cheater.set_pose(&"stand")
		cheater.face(victim.global_position + Vector3.UP * 1.5)
		if scene_hold and scene_hold.on:
			scene_hold.add_cast(cheater)  # (his brain held: he doesn't sit back down to his cards)
		_say_q.append([t + 0.4, cheater, line("earl_warned")])
		if state == &"turn":
			victim.stop_clip()
			_go(&"draw")
		_note("Earl warned: up out of his chair")
	else:
		_note("you shout at Cody")
	_say_q.append([t + 1.0, victim, line("cody_warned") if first else line("cody_shut")])
	if first:
		fact("nolaw.warned_earl", true)
		_answered(&"warned_earl", cheater)


## E sat and held (PlayerSeat's breaker), Cody in and Earl not yet shot: Cody, if he's in your reach
## (`grab_target`: up and at him); else `true`, you shake off the stranger's hand and stand (from the south
## chair Cody kicks 3.5 m off: you go to him and E there, as anywhere); before Cody's in, null (the
## stranger's hand holds you: "Sit still.").
func seat_breaker(p: Node) -> Variant:
	if not _live_for_you() or not (p is Player):
		return null
	_stood_up()
	var man := grab_target(p)
	return man if man != null else true


## Cody within `grab_m` of you and `grab_view_deg` of your view, Earl not yet shot; else null.
func grab_target(p: Node) -> HumanBody:
	if not _live_for_you() or not (p is Player):
		return null
	var pl := p as Player
	var at := victim.global_position + Vector3.UP * 1.1
	var flat := victim.global_position - pl.global_position
	flat.y = 0.0
	var fwd := -pl.camera.global_basis.z
	if flat.length() > float(_ans().get("grab_m", 1.9)) \
			or rad_to_deg(fwd.angle_to(at - pl.camera.global_position)) > float(_ans().get("grab_view_deg", 75.0)):
		return null
	return victim


## Up out of your chair against the stranger's word: his answer (once).
func _stood_up() -> void:
	did[&"stood"] = true
	if not _stranger_spoke and stranger != null and is_instance_valid(stranger) and stranger.physiology.is_conscious():
		_stranger_spoke = true
		_say_q.append([t + 0.6, stranger, line("stranger_grabbed")])


## Your hands on Cody, or a glass at him: he turns on you, gun and all, and has his say (`answer_s`, once
## he's on his feet), the stranger his; then back to Earl where he left off. Regard and news once a kind.
func _cody_answers(kind: StringName) -> void:
	var p := player()
	var throw := kind in [&"throw", &"throw_at"]
	var verb := &"threw_at_cody" if throw else &"grabbed_cody"
	if kind == &"throw_at" and t - float(did.get(&"_thrown_t", -100.0)) < 2.0:
		return  # (the glass you threw at him, landing: one answer)
	if throw:
		did[&"_thrown_t"] = t
	var n := int(did.get(verb, 0)) + 1
	did[verb] = n
	_note("you at Cody (%s)" % kind)
	if victim.physiology.is_conscious():
		var key := "cody_thrown" if throw else ("cody_grabbed" if not did.has(&"_grab_said") else "cody_grabbed_again")
		if not throw:
			did[&"_grab_said"] = true
		_ans_line = line(key)
		if state == &"after":
			_say_q.append([t + 0.5, victim, _ans_line])
			_ans_line = ""
		elif _ans_t < 0.0:
			_ans_state = state
			_ans_t = 0.0
			_ans_up_t = -1.0
			_ans_aimed = false
		else:
			_ans_up_t = -1.0  # (again: he's at it again, his time with you starts over)
	if not _stranger_spoke and stranger != null and is_instance_valid(stranger) and stranger.physiology.is_conscious():
		_stranger_spoke = true
		_say_q.append([t + float(_ans().get("stranger_after_s", 1.6)), stranger, line("stranger_grabbed")])
	fact("nolaw.went_for_cody", true)
	if n == 1:
		_answered(verb, victim)


## Cody on you: up off the floor if you put him there (or down for good: it ends), then his gun and his
## word on you `answer_s`, then the beat he was in again (his kick, his draw, Earl).
func _answer_step(delta: float) -> void:
	_ans_t += delta
	if victim == null or not is_instance_valid(victim) or not victim.physiology.is_conscious():
		_ans_t = -1.0
		_note("Cody's down")
		_end(&"cody_down")
		return
	if victim.limp:
		if _ans_t > float(_ans().get("rise_wait_s", 8.0)):
			_ans_t = -1.0
			_note("Cody's down")
			_end(&"cody_down")
		return
	var p := player()
	if _ans_up_t < 0.0:
		_ans_up_t = _ans_t
		victim.stop_clip()
		if _ans_line != "":
			speak(victim, _ans_line)
			_ans_line = ""
	if p != null:
		victim.face(p.global_position + Vector3.UP * 1.3)
		if not victim.gun_holstered:
			victim.set_pose(&"aim")
			if not _ans_aimed:
				_ans_aimed = true
				Events.deed.emit(victim, &"aim_at", p, victim.global_position)
		else:
			victim.set_pose(&"stand")
	if _ans_t - _ans_up_t > float(_ans().get("answer_s", 2.8)):
		_ans_t = -1.0
		var b := victim.get_node_or_null(^"Brain") as OutlawBrain
		if b != null and p != null:
			b.relations.stand_down(p)  # he's said his piece: you're not his business tonight
		victim.set_pose(&"stand")
		_note("Cody back to Earl")
		if shots > 0:
			_go(_ans_state)
		elif not victim.gun_holstered:
			_go(&"approach")
		else:
			_route.clear()
			_go(&"come")


## Lines due now (said by a man still able to).
func _say_step() -> void:
	var i := 0
	while i < _say_q.size():
		var q: Array = _say_q[i]
		if t >= float(q[0]):
			_say_q.remove_at(i)
			var man := q[1] as HumanBody
			if man != null and is_instance_valid(man) and man.physiology.is_conscious():
				speak(man, String(q[2]))
		else:
			i += 1


## What you did that night, kept: the room's regard (each man in it who could see it, and the table's men
## and Earl whatever they saw: it was done in front of them) and the news (TownNews.night).
func _answered(verb: StringName, to: Node) -> void:
	var p := player()
	if folk == null or p == null:
		return
	var at := game.centre() if game else p.global_position
	var men: Array = []
	for pid: StringName in folk.people:
		var man: HumanBody = folk.people[pid]
		if man != null and is_instance_valid(man) and man.physiology.is_conscious() \
				and man.global_position.distance_to(at) < float(_ans().get("room_m", 9.0)):
			men.append(man)
	if folk.regard != null:
		folk.regard.saw_harlan(String(verb), at, p, to if to in folk.people.values() else null, men)
	if folk.news != null:
		folk.news.night(verb, men, at)
	_note("answered: %s (%d in the room)" % [verb, men.size()])


func result() -> Dictionary:
	var r := {"moment": String(moment_name), "state": String(state), "t": snappedf(t, 0.01), "done": done,
			"end": String(end_reason), "shots": shots, "you_held": you_held, "seen_from": seen_from,
			"stranger": String(_str_state), "stranger_chair": String(stranger_chair.name) if stranger_chair and is_instance_valid(stranger_chair) else "",
			"played": played, "broken": String(broken_by), "chair_loose": chair != null and is_instance_valid(chair) and chair.loose, "strikes": strikes.duplicate(),
			"earl_fell": _fell_t >= 0.0, "earl_dead": cheater != null and is_instance_valid(cheater) and not cheater.physiology.alive,
			"game": String(game.state) if game else "", "did": did.duplicate(), "answering": _ans_t >= 0.0, "events": events.duplicate()}
	if cheater != null and is_instance_valid(cheater):
		r["earl"] = cheater.physiology.describe()
	return r


## The night's over (#1527: dawn, or the hours passed by sleep or a wait; ValleyFolk on hours_passed):
## what the murder still held lets go by the system, as only a load did: the table (its `cody` hold:
## the next evening's men deal a new hand), the scene's hold (the barkeep's his own), and Cody and the
## stranger if they're still on the act (gone on their way; a dead one lies as the town's dead), so
## the town's no longer in a story's scene (`_story_on`: the barkeep's "He's busy" all the next night).
func night_over() -> void:
	if not done or _night_let_go:
		return
	_night_let_go = true
	_release_you()
	if game:
		game.let_go(&"cody")
	if scene_hold and scene_hold.on:
		scene_hold.release(&"night_over")
	if _hushed:
		_hush(0.0)
	if folk != null and is_instance_valid(folk):
		for id: StringName in [StringName(_cody.get("id", "cody")), StringName(_str.get("id", "stranger"))]:
			if folk.state.get(id) != &"act":
				continue
			var man := folk.folk_man(id)
			if man != null and (not man.physiology.alive or man.limp):
				folk.state[id] = &"dead"  # he lies where he fell (the undertaker's, as any dead man)
				continue
			folk.release(id)
			if man == victim:
				victim = null
			elif man == stranger:
				stranger = null
				_str_state = &"gone"
	_cody_going = -1.0
	_note("the night's over: let go")


## Take back what it put in the world (its men), and let everyone go; Earl, if dead, stays dead.
func reset() -> void:
	remove_from_group(&"shout_takers")
	if Events.deed.is_connected(_on_deed):
		Events.deed.disconnect(_on_deed)
	_release_you()
	if game:
		game.let_go(&"cody")
	if folk != null and is_instance_valid(folk):
		for id: StringName in [StringName(_cody.get("id", "cody")), StringName(_str.get("id", "stranger"))]:
			if folk.state.get(id) == &"act":
				folk.release(id)
		if folk.murder == self:
			folk.murder = null
	queue_free()
