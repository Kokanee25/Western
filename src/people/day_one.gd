class_name DayOne
extends Node
## Day 1's supply run (#1850; data config/day_one.json, its _doc has the whole of it). Sean, 2026-12-11:
## day 1 is Harlan's monthly run for the month's goods, and the sheriff interrupts it; the afternoon is
## filled from the town (the store, the livery, the barber, the editor, the drunk, the folk staring), and
## the reason to go to the saloon tonight is #1874's C: the sheriff asks him on the cot (SheriffOnRoad's
## evening cue), then the foreman's man finds him in the street.
##
## Three kinds of beat, each a man saying a list of `beats` to Harlan:
## - `approach`: a man comes up to you unbidden (an act man of ValleyFolk's, `take`n out of your view,
##   walked to you by the town's ways, then back the way he came and out of the world unseen);
## - `talk`: E at a day man (the storekeeper, the liveryman): called off his day (ValleyFolk's `call_out`)
##   he stands and faces you, then goes back to it (`call_over`). In the store with its keeper in on the
##   book, he comes to his counter;
## - `door`: E at a door with nobody's body behind it (the barber): a voice through the door, and his bath
##   an hour in the dark (PlayerSleep.pass_time) with the shop's talk heard through the partition.
## A beat says its words, may ask (a nod or a shake, HeadGesture), may take money (PlayerPurse) and sets
## StoryState facts (`run.*`, the notebook's list struck through by them; `day1.*`). Facts are the state:
## nothing here needs saving but a talk in progress, which a sleep can't interrupt.

const DATA := "res://config/day_one.json"
const LOOK_EVERY := 0.25

var folk: ValleyFolk
var d: Dictionary = {}
var t := 0.0
## What's being said now: {kind, id, a (its data), man, i (beat), wait, phase (come, talk, ask, go, dark),
## route, ri, began, answer}. Empty when nothing is.
var cur := {}
## An approach's man walking off once he's said his piece (#1970: while he was `cur` he held E and the
## talks, so Hollis, by the door the messenger left by, wouldn't sell for as long as you watched him go).
var leaving := {}
## What happened: [kind, id, what, t].
var log: Array = []
## The talk or door offered to you now ("" none) and its man.
var offer := ""
var offer_man: HumanBody
## An approach's id -> when its needs (and you out in town) first held.
var _since := {}
## The storekeeper called to his counter for you (#1850): his id while he waits there.
var _counter := &""
var gesture := HeadGesture.new()
var _look_t := 0.0
var _told := ""
var _asked_once := false
static var _data: Dictionary = {}


static func load_data() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(DATA):
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		_data = v if v is Dictionary else {}
	return _data


func _init(f: ValleyFolk = null) -> void:
	folk = f
	d = load_data()
	name = "DayOne"


func _ready() -> void:
	add_to_group(&"claims_use")  # E at the man is the talk's, not a shove
	add_to_group(&"knock_doors")  # the barber's door (door_near, knock)
	add_to_group(&"day_one")
	add_to_group(&"talks_first")  # E at the man before the door he's by (PlayerKnock)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null


func _n(k: String, dflt: float) -> float:
	return float(d.get(k, dflt))


## A talk broken off (you walked away, he's gone): the beat it stopped at, by its id (#1879: Hiram's was marked done at
## his first line, so walking off lost the hinge for good). E at him goes on from there.
var _left := {}


## The talk `id` can be had: on offer, or broken off with beats still to say.
func talk_on(id: String) -> bool:
	var a: Dictionary = (d.get("talk", {}) as Dictionary).get(id, {})
	if offered(a):
		return true
	if a.is_empty() or not _left.has(id):
		return false
	return ValleyFolk.story_holds(a.get("needs", {})) \
			and (not a.has("hours") or folk == null or FolkDayBook.in_hours(folk.hour(), a.hours))


func _cut() -> void:
	if String(cur.get("kind", "")) == "talk" and int(cur.i) < ((cur.a as Dictionary).get("beats", []) as Array).size():
		_left[String(cur.id)] = int(cur.i)


## Does a beat-list's data hold now (its needs, its once not set, its hours)?
func offered(a: Dictionary) -> bool:
	if a.is_empty() or not ValleyFolk.story_holds(a.get("needs", {})):
		return false
	if a.has("once") and StoryState.has_fact(String(a.once)):
		return false
	if a.has("hours") and folk != null and not FolkDayBook.in_hours(folk.hour(), a.hours):
		return false
	return true


# --- The step ------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	t += delta
	var p := _player()
	if p == null or folk == null or d.is_empty():
		return
	if not leaving.is_empty():
		_go_step(p, delta)
	if not cur.is_empty():
		_run(p, delta)
		if not coming():
			return
	_look_t -= delta
	var pressed := p.input_enabled and Input.is_action_just_pressed(&"interact")
	if _look_t > 0.0 and not pressed:
		return
	_look_t = LOOK_EVERY
	_counter_step(p)
	if cur.is_empty():
		_approach_look(p)
	_offer_step(p)
	if pressed and offer != "" and offer_man != null and claims_use(p):
		start_talk(offer, p)


## A man on his way up to you and nothing said yet: E at another man is that man's (#1879: for the minute the
## foreman's man took, E at Hollis or Hiram did nothing, or opened the horse's list).
func coming() -> bool:
	return String(cur.get("kind", "")) == "approach" and String(cur.get("phase", "")) == "come"


func claims_use(p: Player) -> bool:
	if p == null or p != _player():
		return false
	if not cur.is_empty() and not coming():
		return true
	if offer != "" and offer_man != null and is_instance_valid(offer_man) and _faced(p, offer_man):
		return true
	# At one of our doors on offer, E is the knock, not the hand on its leaf (#2049: the barber's has a real door now).
	var fwd := p.get_forward()
	fwd.y = 0.0
	return not door_near(p.global_position, fwd.normalized(), p.tuning.knock_reach).is_empty()


## PlayerKnock's: a talk on offer before you (E is it, not the door behind him).
func talk_offered(p: Player) -> bool:
	return (cur.is_empty() or coming()) and offer != "" and offer_man != null and is_instance_valid(offer_man) and _faced(p, offer_man)


# --- Approaches (the foreman's man, the editor) ----------------------------------------------------------

## Out in town: under no building's roof, and within `town_m` of Main Street (between the doctor's and the
## store's doors).
func out_in_town(p: Player) -> bool:
	if RealLook.inside_building(get_tree(), p.global_position + Vector3.UP):
		return false
	var a := folk.places.at(&"doctor")
	var b := folk.places.at(&"general_store")
	if a == Vector3.INF or b == Vector3.INF:
		return true
	var at := Vector2(p.global_position.x, p.global_position.z)
	var near := Geometry2D.get_closest_point_to_segment(at, Vector2(a.x, a.z), Vector2(b.x, b.z))
	return at.distance_to(near) < _n("town_m", 45.0)


func _approach_look(p: Player) -> void:
	for id: String in (d.get("approach", {}) as Dictionary):
		if id.begins_with("_"):
			continue
		var a: Dictionary = d.approach[id]
		if not offered(a) or folk._story_on() or not out_in_town(p) or (p.sleep != null and p.sleep.sleeping) \
				or not leaving.is_empty():
			_since.erase(id)
			continue
		var since: float = _since.get_or_add(id, t)
		if t - since >= float(a.get("after_s", 10.0)):
			if start_approach(id, p):
				return


## Bring the approach's man in out of your view and walk him to you. False if there's nowhere to bring
## him from (tried again later).
func start_approach(id: String, p: Player) -> bool:
	var a: Dictionary = (d.get("approach", {}) as Dictionary).get(id, {})
	if a.is_empty():
		return false
	var from := _spawn_point(p, a.get("spawn_m", [12.0, 26.0]))
	if from.is_empty():
		_since[id] = t  # (nowhere unseen to come from: again in a while)
		return false
	var man := folk.take(StringName(String(a.who)), from[0], p.global_position)
	if man == null:
		_since[id] = t + 1e6  # (no such man: never)
		return false
	cur = {"kind": "approach", "id": id, "a": a, "man": man, "i": 0, "wait": 0.0, "phase": "come",
			"route": from[1], "ri": 0, "began": t, "from": from[0]}
	_note("approach", id, "come")
	return true


## A point of the town's ways `range` m off you, out of your view, with a way from it to you:
## [point, route]. [] if none.
func _spawn_point(p: Player, range: Array) -> Array:
	var me := p.global_position
	var fwd := p.get_forward()
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var found: Array = []
	for n: StringName in folk.places.points:
		var at: Vector3 = folk.places.points[n]
		var to := at - me
		if absf(to.y) > 2.5:
			continue
		to.y = 0.0
		var dist := to.length()
		if dist < float(range[0]) or dist > float(range[1]):
			continue
		var behind := -fwd.dot(to / dist)  # 1 straight behind you
		if behind < -0.2:
			continue  # in front of you: you'd see him appear
		if RealLook.inside_building(get_tree(), at + Vector3.UP):
			continue
		found.append([behind, at])
	found.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var space := p.get_world_3d().direct_space_state
	for k in mini(found.size(), 4):
		var at: Vector3 = found[k][1]
		if _seen(p, at):
			continue
		var r := folk.places.route_to_point(space, at, me)
		if not r.is_empty():
			return [at, r]
	return []


## Could you see a man standing at `at` (his head in your view and nothing between)?
func _seen(p: Player, at: Vector3) -> bool:
	var eye := p.camera.global_position if p.camera else p.global_position + Vector3.UP * 1.6
	var head := at + Vector3.UP * 1.6
	var to := head - eye
	if (-p.camera.global_basis.z if p.camera else p.get_forward()).angle_to(to) > deg_to_rad(70.0):
		return false
	var q := PhysicsRayQueryParameters3D.create(eye, head)
	q.exclude = [p.get_rid()]
	return p.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _come_step(p: Player, delta: float) -> void:
	var man: HumanBody = cur.man
	var a: Dictionary = cur.a
	var stop := float(a.get("stop_m", 1.8))
	var flat := _flat(man.global_position, p.global_position)
	if flat <= stop:
		_begin_talk(p)
		return
	if t - float(cur.began) > float(a.get("come_s", 60.0)):
		_give_up(p, "never got to you")
		return
	var r: Array = cur.route
	var ri := int(cur.ri)
	var target: Vector3
	if ri < r.size() - 1:
		target = r[ri]
		if _flat(man.global_position, target) < 0.5:
			cur.ri = ri + 1
	else:
		# The last leg: to you where you are now, stopping short.
		var to := man.global_position - p.global_position
		to.y = 0.0
		target = p.global_position + to.normalized() * stop * 0.9 if to.length() > 0.01 else p.global_position
		# Far off the way he came (you've walked on): ask the way again.
		if flat > float(a.get("spawn_m", [12.0, 26.0])[1]) + 6.0:
			var nr := folk.places.route_to_point(p.get_world_3d().direct_space_state, man.global_position, p.global_position)
			if not nr.is_empty():
				cur.route = nr
				cur.ri = 0
	man.walk_to(target, float(a.get("walk_mps", 1.4)), delta)


## The approach's man off the way he came: `leaving` now, not `cur` (the town's talks go on meanwhile).
func _leave(ri: int) -> void:
	cur.phase = "go"
	cur.go_t = t
	cur.ri = ri
	leaving = cur
	cur = {}


func _go_step(p: Player, delta: float) -> void:
	if not is_instance_valid(leaving.man):
		leaving = {}
		return
	var man: HumanBody = leaving.man
	var a: Dictionary = leaving.a
	var r: Array = leaving.route
	var ri := int(leaving.ri)
	var gone := t - float(leaving.get("go_t", t)) > 40.0
	if not gone and ri >= 0 and ri < r.size():
		if man.walk_to(r[ri], float(a.get("walk_mps", 1.4)), delta) or _flat(man.global_position, r[ri]) < 0.5:
			leaving.ri = ri - 1
	elif not gone:
		man.walk_to(leaving.from, float(a.get("walk_mps", 1.4)), delta)
	# Out of the world once you can't see him and he's a way off (or it's taking too long and you can't).
	if (_flat(man.global_position, p.global_position) > 14.0 or gone or ri < 0) and not _seen(p, man.global_position):
		folk.release(StringName(String(a.who)))
		_note("approach", String(leaving.id), "gone")
		leaving = {}


func _give_up(p: Player, why: String) -> void:
	_note(String(cur.kind), String(cur.id), "gave up: " + why)
	if String(cur.kind) == "approach":
		_since[String(cur.id)] = t  # (again later)
		_leave(int(cur.ri) - 1)
		return
	_end(p)


# --- Talks (E at a man) ----------------------------------------------------------------------------------

## The talk on offer now: a man of `talk` within `talk_m` and faced, its beats offered. Its prompt once.
func _offer_step(p: Player) -> void:
	var best := ""
	var best_man: HumanBody = null
	var best_d := _n("talk_m", 2.8)
	if p.seat == null or not p.seat.seated():
		for id: String in (d.get("talk", {}) as Dictionary):
			if id.begins_with("_"):
				continue
			var a: Dictionary = d.talk[id]
			if not talk_on(id):
				continue
			var who := StringName(String(a.who))
			var man := folk.folk_man(who)
			# (In the world on his day: at his spot, called, or on his way somewhere: E stops him.)
			if man == null or not man.physiology.is_conscious() or folk.state.get(who) in [&"out", &"dead", &"act"]:
				continue
			var brain := man.get_node_or_null(^"Brain") as CivilianBrain
			if brain == null or not TownNews._calm(brain):
				continue
			var dist := _flat(man.global_position, p.global_position)
			if dist < best_d and _faced(p, man):
				best_d = dist
				best = id
				best_man = man
	offer = best
	offer_man = best_man
	if best != "" and best != _told and p.wounds:
		_told = best
		p.wounds.hint(String((d.talk[best] as Dictionary).get("prompt", "E: talk")), 2.0)
	elif best == "":
		_told = ""


func _faced(p: Player, man: Node3D) -> bool:
	var eye := p.camera.global_position if p.camera else p.global_position + Vector3.UP * 1.6
	var to := man.global_position + Vector3.UP * 1.4 - eye
	var look := -p.camera.global_basis.z if p.camera else p.get_forward()
	return rad_to_deg(look.angle_to(to)) < _n("view_deg", 35.0) or _flat(man.global_position, p.global_position) < 1.0


## Start the talk `id` with its man (E at him). True if it began.
func start_talk(id: String, p: Player) -> bool:
	var a: Dictionary = (d.get("talk", {}) as Dictionary).get(id, {})
	var who := StringName(String(a.get("who", "")))
	var man := folk.folk_man(who)
	if man == null or not (cur.is_empty() or coming()):
		return false
	if coming():
		_give_up(p, "you're talking to another")  # (he comes again after)
	if folk.state.get(who) != &"called":
		folk.roster.call_out(who)  # off his day (or his way in): he stops for you
	# The knock he came to is this talk's now (#1879: 45 s after a knock at the store his answer ran out and he
	# went in, and was freed, with the goods half told; every later talk of day 1 stopped with him).
	folk.answering.erase(who)
	folk.coming_to_door.erase(who)
	var b := man.get_node_or_null(^"Brain") as CivilianBrain
	if b:
		b.go_to(man.global_position, p.global_position + Vector3.UP * 1.5)
	if _counter == who:
		_counter = &""
	cur = {"kind": "talk", "id": id, "a": a, "man": man, "i": int(_left.get(id, 0)), "wait": 0.0, "phase": "talk", "began": t}
	_note("talk", id, "on from %d" % int(cur.i) if _left.has(id) else "begin")
	_left.erase(id)
	offer = ""
	return true


## In the store with its keeper in on the book and his talk to come: he comes from the back to his
## counter for you; you gone out again, back to his day.
func _counter_step(p: Player) -> void:
	var a: Dictionary = (d.get("talk", {}) as Dictionary).get("store", {})
	if a.is_empty():
		return
	var who := StringName(String(a.who))
	var place := &"general_store"
	if _counter != &"":
		if folk.state.get(who) != &"called" or not folk.past_door(place, p.global_position) or not talk_on("store"):
			if folk.state.get(who) == &"called" and cur.is_empty():
				folk.call_over(who)
			_counter = &""
		return
	if not talk_on("store") or not folk.shop_open(place) or not folk.past_door(place, p.global_position):
		return
	if not folk.book.inside(place).has(who) or folk.answering.has(who):
		return
	var sh: Dictionary = (folk.data.get("shops", {}) as Dictionary).get(String(place), {})
	var ins: Dictionary = sh.get("inside", {})
	var u := folk.roster.hall_use(String(ins.get("hall", "")), String(ins.get("use", ""))) if ins.has("use") else []
	var man := folk.roster.call_out(who, true)
	if man == null:
		return
	_counter = who
	var b := man.get_node_or_null(^"Brain") as CivilianBrain
	if b and not u.is_empty():
		b.go_to(u[0], p.global_position + Vector3.UP * 1.5)
	_note("talk", "store", "to his counter")


# --- The barber's door -------------------------------------------------------------------------------

## The door's point: its `spot` (a ValleyFolk spot, the walk before it), else its lot's door place.
func door_point(id: String) -> Vector3:
	var a: Dictionary = (d.get("door", {}) as Dictionary).get(id, {})
	if a.is_empty() or folk == null:
		return Vector3.INF
	if folk.places.has(StringName(String(a.get("place", "")))):
		return folk.places.at(StringName(String(a.place)))
	var sp := folk.roster.spot(String(a.get("spot", "%s_walk" % String(a.get("lot", id)))))
	if sp.is_empty():
		return Vector3.INF
	return folk.roster.spot_point(sp)[0]


## PlayerKnock's: the door you're at, if it's one of ours and on offer.
func door_near(at: Vector3, fwd: Vector3, reach: float) -> Dictionary:
	if folk == null or not cur.is_empty():
		return {}
	for id: String in (d.get("door", {}) as Dictionary):
		if id.begins_with("_"):
			continue
		var a: Dictionary = d.door[id]
		if not offered(a):
			continue
		var pt := door_point(id)
		if pt == Vector3.INF:
			continue
		var to := pt - at
		if absf(to.y) > 1.6:
			continue
		to.y = 0.0
		if to.length() > maxf(reach, float(a.get("reach_m", 2.4))):
			continue
		return {"place": StringName(id), "at": pt, "heard": true}
	return {}


## PlayerKnock's: the knock at our door begins its talk.
func knock(place: StringName, _by: Node, _at: Vector3) -> Array:
	var a: Dictionary = (d.get("door", {}) as Dictionary).get(String(place), {})
	if a.is_empty() or not cur.is_empty():
		return []
	cur = {"kind": "door", "id": String(place), "a": a, "man": null, "i": 0, "wait": 0.6, "phase": "talk", "began": t,
			"at": door_point(String(place))}
	_note("door", String(place), "knocked")
	return [StringName(String(place))]


# --- The beats -------------------------------------------------------------------------------------------

func _run(p: Player, delta: float) -> void:
	# (A freed body equals null and can't be read into a typed var: it stopped here every frame, #1879.)
	if typeof(cur.get("man")) == TYPE_OBJECT and not is_instance_valid(cur.get("man")):
		_cut()
		_note(String(cur.kind), String(cur.id), "man freed")
		cur = {}
		return
	var man: HumanBody = cur.get("man")
	if man != null and not man.physiology.is_conscious():
		_cut()
		cur.man = null
		_note(String(cur.kind), String(cur.id), "man gone")
		cur = {}
		return
	match String(cur.phase):
		"come":
			_come_step(p, delta)
			return
		"dark":
			return
	# Walked off: it ends where it is (the facts said so far are kept).
	var from: Vector3 = man.global_position if man != null else cur.get("at", p.global_position)
	if _flat(from, p.global_position) > _n("leave_m", 7.0):
		_note(String(cur.kind), String(cur.id), "walked off")
		_end(p)
		return
	if man != null and String(cur.phase) != "dark":
		man.face(p.global_position + Vector3.UP * 1.5)
	if String(cur.phase) == "ask":
		_ask_step(p, delta)
		return
	cur.wait = float(cur.wait) - delta
	if float(cur.wait) > 0.0:
		return
	var beats: Array = (cur.a as Dictionary).get("beats", [])
	var i := int(cur.i)
	if i >= beats.size():
		_end(p)
		return
	var b := beat_of(beats[i])
	# A man come up to you talks on only once you've turned to him (the first beat's his hail: the
	# critic, #1850, heard the whole invitation from a man he never saw); he waits `unseen_s` at most.
	if i > 0 and man != null and String(cur.kind) == "approach" and not _seen(p, man.global_position) \
			and float(cur.get("unseen", 0.0)) < _n("unseen_s", 10.0):
		cur.unseen = float(cur.get("unseen", 0.0)) + delta
		return
	var words := String(b.get("say", ""))
	_say(p, words)
	_set_facts(b.get("facts", {}))
	if b.has("pay") and not (b.pay is Dictionary):
		_pay(p, b, int(b.pay))
	if b.has("ask"):
		cur.phase = "ask"
		cur.ask_t = -_say_s(words)  # (the question's said first)
		gesture = HeadGesture.new()
		cur.asked = false
		return
	cur.i = i + 1
	cur.wait = _say_s(words)


## Beat `b` as the story has it now (#1970: walked past the sheriff and three men said you brought him in):
## its first `by` whose `needs` hold (ValleyFolk.story_holds) puts its own words (`say`, `nod`, `shake`,
## `none`) over the beat's; its facts and asks stay the beat's own.
static func beat_of(b: Dictionary) -> Dictionary:
	for alt: Dictionary in b.get("by", []):
		if ValleyFolk.story_holds(alt.get("needs", {})):
			var out := b.duplicate()
			for k: String in alt:
				if k != "needs" and k != "_doc":
					out[k] = alt[k]
			return out
	return b


func _ask_step(p: Player, delta: float) -> void:
	cur.ask_t = float(cur.ask_t) + delta
	var g := gesture.feed(rad_to_deg(p.rotation.y), p.get_pitch_degrees(), delta)
	if float(cur.ask_t) < 0.0 and g == &"":
		return
	if not cur.asked and p.wounds:
		cur.asked = true
		if not _asked_once:
			_asked_once = true
			p.wounds.say(String(d.get("ask_prompt", "Nod or shake your head")), 5.0)
	var ans := ""
	if g == &"nod" or g == &"shake":
		ans = String(g)
	elif float(cur.ask_t) > _n("answer_s", 9.0):
		ans = "none"
	if ans == "":
		return
	var beats: Array = (cur.a as Dictionary).get("beats", [])
	var b := beat_of(beats[int(cur.i)])
	var reply := String(b.get(ans, ""))
	var paid := true
	var pays: Variant = b.get("pay", {})
	if pays is Dictionary and (pays as Dictionary).has(ans):
		paid = _pay(p, b, int(pays[ans]), true)
		if not paid:
			reply = String(b.get("short", reply))
	var facts: Variant = b.get("facts", {})
	if facts is Dictionary and (facts as Dictionary).has(ans) and (paid or String(cur.kind) != "door"):
		_set_facts(facts[ans])
	(cur as Dictionary)[String(b.ask)] = ans
	cur.answer = ans if paid else "short"
	_note(String(cur.kind), String(cur.id), "%s: %s" % [String(b.ask), cur.answer])
	if reply != "":
		_say(p, reply)
	cur.phase = "talk"
	cur.i = int(cur.i) + 1
	cur.wait = _say_s(reply) if reply != "" else 0.3


## Pay `cents` for beat `b`: true if paid. Short, its `short` line (unless `quiet`, the caller's to say),
## and its facts set anyway if `free_if_short`.
func _pay(p: Player, b: Dictionary, cents: int, quiet := false) -> bool:
	if cents <= 0:
		return true
	if p.purse != null and p.purse.pay(cents, StringName("day_one." + String(cur.id))):
		if p.wounds:
			p.wounds.say("Paid %s." % PlayerPurse.money(cents), 2.0)
		return true
	if not quiet and b.has("short"):
		_say(p, String(b.short))
	if bool(b.get("free_if_short", false)):
		return true
	return false


func _say(p: Player, words: String) -> void:
	if words == "":
		return
	var man: HumanBody = cur.get("man")
	if man != null:
		man.face(p.global_position + Vector3.UP * 1.5)
		folk.say_soon(man, words, {"tier": Speech.Tier.SCENE, "key": "day_one.%s" % String(cur.id), "pin": true})
		folk.heard.append([String(man.person_id), "day_one.%s" % String(cur.id), words])
	elif p.wounds:
		var who := String((cur.a as Dictionary).get("speaker", ""))
		p.wounds.say("%s: \"%s\"" % [who, words] if who != "" else words, _say_s(words) + 1.0)
	log.append([String(cur.kind), String(cur.id), "said", words, t])


func _say_s(words: String) -> float:
	return float(words.length()) / maxf(_n("cps", 15.0), 1.0) + _n("gap_s", 1.1)


func _set_facts(f: Variant) -> void:
	if not f is Dictionary:
		return
	var clock := get_tree().get_first_node_in_group(&"day_cycle") as DayCycle if is_inside_tree() else null
	for k: String in f:
		if k.begins_with("_") or k in ["nod", "shake", "none"]:
			continue
		if clock:
			StoryState.set_fact(k, f[k], clock.day, clock.time_of_day)
		else:
			StoryState.set_fact(k, f[k])


## The beats done (or walked off): the man back to his day, or away; the bath taken.
func _end(p: Player) -> void:
	var kind := String(cur.kind)
	var a: Dictionary = cur.a
	var said_all := int(cur.i) >= (a.get("beats", []) as Array).size()
	_note(kind, String(cur.id), "done" if said_all else "cut")
	if not said_all:
		_cut()
	match kind:
		"approach":
			_set_facts({String(a.get("once", "")): true} if a.has("once") and not StoryState.has_fact(String(a.once)) else {})
			_leave((cur.route as Array).size() - 1)
			return
		"talk":
			folk.call_over(StringName(String(a.who)))
		"door":
			var bath: Dictionary = a.get("bath", {})
			if not bath.is_empty() and String(cur.get("answer", "")) == String(bath.get("on", "nod")) and p.sleep != null:
				cur.phase = "dark"
				_bath(p, bath)
				return
	cur = {}


func _bath(p: Player, bath: Dictionary) -> void:
	var ok: bool = await p.sleep.pass_time(float(bath.get("pass_h", 1.0)), &"bath", bath.get("during", []))
	if ok:
		_set_facts(bath.get("facts", {}))
		if p.wounds and bath.has("after"):
			p.wounds.say(String(bath.after), 4.0)
		_note("door", String(cur.get("id", "")), "bathed")
	cur = {}


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _begin_talk(p: Player) -> void:
	cur.phase = "talk"
	cur.wait = 0.2
	var man: HumanBody = cur.man
	man.face(p.global_position + Vector3.UP * 1.5)
	_note("approach", String(cur.id), "talk")


func _note(kind: String, id: String, what: String) -> void:
	log.append([kind, id, what, t])


func report() -> Dictionary:
	return {"cur": {} if cur.is_empty() else {"kind": cur.kind, "id": cur.id, "phase": cur.phase, "i": cur.i},
			"leaving": "" if leaving.is_empty() else String(leaving.id),
			"offer": offer, "log": log.slice(-12), "since": _since.duplicate(), "counter": String(_counter)}
